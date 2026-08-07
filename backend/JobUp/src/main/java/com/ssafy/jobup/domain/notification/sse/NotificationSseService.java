package com.ssafy.jobup.domain.notification.sse;

import com.ssafy.jobup.domain.notification.dto.NotificationResponse;
import com.ssafy.jobup.domain.notification.service.NotificationQueryService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.io.IOException;
import java.time.Instant;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 회원별 SSE 연결을 보관하고 서버에서 클라이언트로 실시간 알림을 전달한다.
 *
 * <p>SSE는 서버→클라이언트 단방향 통신에 적합하며 Spring의 {@link SseEmitter}를
 * 사용한다. 한 회원이 여러 브라우저·기기에서 앱을 열 수 있으므로 회원 ID 하나에
 * 여러 emitter를 보관한다.</p>
 *
 * <p>연결 저장소는 스케줄러·비동기 발송·HTTP 요청 스레드가 동시에 접근할 수 있어
 * {@link ConcurrentHashMap}과 concurrent key set을 사용한다. 연결 종료·시간초과·전송
 * 실패 시 emitter를 즉시 제거하여 메모리 누수를 방지한다.</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationSseService {

    private static final String EVENT_NOTIFICATION = "notification";
    private static final String EVENT_HEARTBEAT = "heartbeat";
    private static final String EVENT_QUEUE_UPDATE = "queue-update";

    private final NotificationQueryService notificationQueryService;
    private final ConcurrentHashMap<Long, Set<SseEmitter>> emitters = new ConcurrentHashMap<>();

    @Value("${notification.sse.timeout-millis:1800000}")
    private long timeoutMillis;

    /**
     * 회원의 SSE 연결을 생성하고 연결 확인 이벤트 및 누락 알림을 전송한다.
     *
     * @param memberId JWT에서 확인한 연결 회원 ID
     * @param lastEventId 클라이언트가 마지막으로 받은 알림 ID. 재접속 시 누락 복구에 사용한다.
     */
    public SseEmitter connect(Long memberId, Long lastEventId) {
        SseEmitter emitter = new SseEmitter(timeoutMillis);
        emitters.computeIfAbsent(memberId, ignored -> ConcurrentHashMap.newKeySet()).add(emitter);

        Runnable cleanup = () -> remove(memberId, emitter);
        // 종료 원인과 관계없이 같은 정리 로직을 실행해 emitter가 저장소에 남지 않게 한다.
        emitter.onCompletion(cleanup);
        emitter.onTimeout(cleanup);
        emitter.onError(ignored -> cleanup.run());

        // 연결 직후 데이터를 한 번 보내 프록시까지 스트림 헤더가 전달됐음을 확인한다.
        if (!send(memberId, emitter, SseEmitter.event()
                .name("connected")
                .data(java.util.Map.of("connectedAt", Instant.now().toString())))) {
            return emitter;
        }

        // Last-Event-ID 이후 알림을 ID 오름차순으로 보내 실시간 연결 공백을 복구한다.
        for (NotificationResponse missed :
                notificationQueryService.getMissedNotifications(memberId, lastEventId)) {
            if (!sendNotification(memberId, emitter, missed)) {
                break;
            }
        }
        return emitter;
    }

    /** 현재 연결되어 있는 회원의 모든 기기·세션으로 같은 알림을 전달한다. */
    public void send(Long memberId, NotificationResponse notification) {
        Set<SseEmitter> memberEmitters = emitters.get(memberId);
        if (memberEmitters == null) {
            return;
        }
        memberEmitters.forEach(emitter -> sendNotification(memberId, emitter, notification));
    }

    /**
     * 대기열 변동 신호를 회원의 모든 연결로 전달한다. 휘발성 이벤트라 SSE id를 붙이지
     * 않으며(Last-Event-ID 복구 대상 아님), 놓친 클라이언트는 다음 조회 때 따라잡는다.
     */
    public void sendQueueUpdate(Long memberId, Long jobPostId) {
        Set<SseEmitter> memberEmitters = emitters.get(memberId);
        if (memberEmitters == null) {
            return;
        }
        memberEmitters.forEach(emitter -> send(memberId, emitter, SseEmitter.event()
                .name(EVENT_QUEUE_UPDATE)
                .data(java.util.Map.of("jobPostId", jobPostId))));
    }

    /**
     * ALB·프록시의 idle timeout보다 짧은 주기로 heartbeat를 보내 연결을 유지한다.
     * 전송에 실패한 연결은 공통 send 메서드에서 자동으로 정리된다.
     */
    @Scheduled(fixedDelayString = "${notification.sse.heartbeat-millis:25000}")
    public void heartbeat() {
        emitters.forEach((memberId, memberEmitters) ->
                memberEmitters.forEach(emitter -> send(memberId, emitter, SseEmitter.event()
                        .name(EVENT_HEARTBEAT)
                        .data(Instant.now().toString()))));
    }

    private boolean sendNotification(
            Long memberId,
            SseEmitter emitter,
            NotificationResponse notification
    ) {
        // notificationId를 SSE id로 사용해야 클라이언트가 재접속 때 Last-Event-ID를 보낼 수 있다.
        return send(memberId, emitter, SseEmitter.event()
                .id(notification.notificationId().toString())
                .name(EVENT_NOTIFICATION)
                .data(notification));
    }

    private boolean send(Long memberId, SseEmitter emitter, SseEmitter.SseEventBuilder event) {
        try {
            emitter.send(event);
            return true;
        } catch (IOException | IllegalStateException exception) {
            // 끊어진 emitter를 다음 발송에서도 반복 사용하지 않도록 실패 즉시 제거한다.
            remove(memberId, emitter);
            try {
                // map에서만 제거하면 Servlet async 요청은 timeout까지 살아남을 수 있다.
                emitter.completeWithError(exception);
            } catch (IllegalStateException ignored) {
                // 이미 컨테이너가 완료한 emitter라면 추가로 종료할 작업이 없다.
            }
            log.debug("SSE connection removed after send failure. memberId={}", memberId);
            return false;
        }
    }

    /** 회원의 emitter 집합에서 연결 하나를 제거하고 빈 집합이면 회원 키도 함께 정리한다. */
    private void remove(Long memberId, SseEmitter emitter) {
        Set<SseEmitter> memberEmitters = emitters.get(memberId);
        if (memberEmitters == null) {
            return;
        }
        memberEmitters.remove(emitter);
        if (memberEmitters.isEmpty()) {
            emitters.remove(memberId, memberEmitters);
        }
    }
}
