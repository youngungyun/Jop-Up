package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.notification.dto.NotificationResponse;
import com.ssafy.jobup.domain.notification.entity.MemberNotification;
import com.ssafy.jobup.domain.notification.entity.NotificationType;
import com.ssafy.jobup.domain.notification.push.PushNotificationGateway;
import com.ssafy.jobup.domain.notification.repository.MemberNotificationRepository;
import com.ssafy.jobup.domain.notification.sse.NotificationSseService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.time.LocalDateTime;
import java.util.Objects;

/**
 * 커밋이 끝난 알림 이벤트를 저장하고 SSE·FCM 두 채널로 전달하는 핵심 오케스트레이터이다.
 *
 * <p>처리 순서는 다음과 같다.</p>
 * <ol>
 *     <li>jobPostId로 공고를 조회하여 사용자에게 보여줄 제목과 본문을 만든다.</li>
 *     <li>수신자별 알림 내역을 DB에 저장해 조회·재접속 복구의 기준을 만든다.</li>
 *     <li>앱이 열려 있으면 SSE로 인앱 알림을 전달한다.</li>
 *     <li>앱이 백그라운드 또는 종료 상태일 수 있으므로 FCM 푸시도 함께 전달한다.</li>
 * </ol>
 *
 * <p>{@code AFTER_COMMIT}은 원래 도메인 트랜잭션이 실패했는데 알림만 먼저 나가는 문제를
 * 막는다. {@code @Async}와 {@code REQUIRES_NEW}는 알림의 지연·장애가 본 업무 응답과
 * 트랜잭션에 영향을 주지 않게 한다.</p>
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class NotificationDispatchListener {

    private final JobPostRepository jobPostRepository;
    private final MemberNotificationRepository notificationRepository;
    private final PushNotificationGateway pushNotificationGateway;
    private final NotificationSseService notificationSseService;

    /**
     * 도메인 커밋 이후 별도 스레드·트랜잭션에서 수신자별 알림을 처리한다.
     * fallbackExecution은 트랜잭션 밖에서 호출된 테스트·관리 작업도 발송할 수 있게 한다.
     */
    @Async
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    @TransactionalEventListener(
            phase = TransactionPhase.AFTER_COMMIT,
            fallbackExecution = true
    )
    public void dispatch(NotificationDispatchEvent event) {
        try {
            // 대기열 갱신 신호는 알림이 아니다 — 저장·FCM 없이 SSE로만 즉시 흘려보낸다.
            if (event.type() == NotificationType.QUEUE_UPDATE) {
                event.memberIds().stream()
                        .filter(Objects::nonNull)
                        .distinct()
                        .forEach(memberId ->
                                notificationSseService.sendQueueUpdate(memberId, event.jobPostId()));
                return;
            }

            // 문구에 필요한 공고 정보는 알림 시점에 조회해 도메인이 표시 문구를 알지 않게 한다.
            JobPost jobPost = jobPostRepository.findById(event.jobPostId()).orElse(null);
            if (jobPost == null) {
                log.warn("Notification skipped because job post does not exist. jobPostId={}",
                        event.jobPostId());
                return;
            }

            event.memberIds().stream()
                    // 잘못 포함된 null과 중복 수신자를 제거해 불필요한 중복 저장·발송을 줄인다.
                    .filter(Objects::nonNull)
                    .distinct()
                    .forEach(memberId -> dispatchOne(memberId, jobPost, event));
        } catch (RuntimeException exception) {
            log.error("Notification dispatch failed without affecting the domain transaction. "
                            + "type={}, jobPostId={}",
                    event.type(), event.jobPostId(), exception);
        }
    }

    private void dispatchOne(
            Long memberId,
            JobPost jobPost,
            NotificationDispatchEvent event
    ) {
        MessageContent content = message(event.type(), jobPost.getTitle());
        // 채널 전송 전에 저장해야 SSE 재접속과 알림 목록 조회로 유실을 복구할 수 있다.
        MemberNotification saved = notificationRepository.saveAndFlush(MemberNotification.create(
                memberId,
                jobPost.getId(),
                event.type(),
                content.title(),
                content.body(),
                event.expiresAt()
        ));
        NotificationResponse response = NotificationResponse.from(saved);

        // 한 채널 장애가 다른 채널 발송을 막지 않도록 SSE와 FCM 예외를 각각 격리한다.
        try {
            notificationSseService.send(memberId, response);
        } catch (RuntimeException exception) {
            log.warn("SSE delivery failed. memberId={}, notificationId={}",
                    memberId, response.notificationId(), exception);
        }
        try {
            pushNotificationGateway.send(memberId, response);
        } catch (RuntimeException exception) {
            log.warn("Push delivery failed. memberId={}, notificationId={}",
                    memberId, response.notificationId(), exception);
        }
    }

    /**
     * 공고 제목을 이용해 알림 종류별 사용자 문구를 만든다.
     * 문구 책임을 알림 모듈에 두어 텍스트 변경이 신청·승계 도메인으로 번지지 않게 한다.
     */
    private MessageContent message(NotificationType type, String jobPostTitle) {
        return switch (type) {
            case SUCCESSION_OFFER -> new MessageContent(
                    "빈자리가 났어요",
                    "‘" + jobPostTitle + "’ 근무 승계 제안이 도착했어요."
            );
            case JOB_POST_CANCELED -> new MessageContent(
                    "공고가 취소되었어요",
                    "‘" + jobPostTitle + "’ 공고가 취소되었어요."
            );
            case UNFILLED_WARNING -> new MessageContent(
                    "아직 인원이 부족해요",
                    "‘" + jobPostTitle + "’ 공고의 모집 인원을 확인해 주세요."
            );
            case SURVEY_REQUEST -> new MessageContent(
                    "근무 평가를 남겨주세요",
                    "‘" + jobPostTitle + "’ 근무 상대 평가를 24시간 안에 남겨주세요."
            );
            // dispatch 초입에서 SSE 전용 경로로 빠지므로 여기 도달할 수 없다.
            case QUEUE_UPDATE -> throw new IllegalStateException(
                    "QUEUE_UPDATE는 저장·문구 생성 대상이 아니다.");
        };
    }

    /** 발송 채널들이 공통으로 사용할 완성된 제목과 본문이다. */
    private record MessageContent(String title, String body) {}
}
