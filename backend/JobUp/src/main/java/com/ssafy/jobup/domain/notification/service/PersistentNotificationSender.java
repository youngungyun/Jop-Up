package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.notification.entity.NotificationType;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 도메인의 알림 요청을 Spring 애플리케이션 이벤트로 변환하는 어댑터이다.
 *
 * <p>이 클래스에서는 DB 저장이나 네트워크 발송을 직접 하지 않는다. 호출 도메인의
 * 트랜잭션이 성공적으로 커밋된 뒤 {@link NotificationDispatchListener}가 별도 비동기
 * 트랜잭션에서 실제 작업을 수행하도록 이벤트만 발행한다.</p>
 *
 * <p>계약상 알림 실패는 본 업무를 실패시키면 안 되므로 이벤트 발행 단계의 예외도
 * 모두 이 클래스 안에서 기록하고 호출자에게 전파하지 않는다.</p>
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PersistentNotificationSender implements NotificationSender {

    private final ApplicationEventPublisher eventPublisher;

    /** 단일 대기자를 수신자로 하는 승계 제안 이벤트를 만든다. */
    @Override
    public void notifySuccessionOffer(Long memberId, Long jobPostId, LocalDateTime expiresAt) {
        publish(new NotificationDispatchEvent(
                NotificationType.SUCCESSION_OFFER,
                List.of(memberId),
                jobPostId,
                expiresAt
        ));
    }

    /** 도메인이 계산한 확정자·대기자 전체를 수신자로 하는 공고 취소 이벤트를 만든다. */
    @Override
    public void notifyJobPostCanceled(List<Long> memberIds, Long jobPostId) {
        publish(new NotificationDispatchEvent(
                NotificationType.JOB_POST_CANCELED,
                memberIds,
                jobPostId,
                null
        ));
    }

    /** 공고 소유 구인자 한 명을 수신자로 하는 미충원 경고 이벤트를 만든다. */
    @Override
    public void notifyUnfilledWarning(Long employerId, Long jobPostId) {
        publish(new NotificationDispatchEvent(
                NotificationType.UNFILLED_WARNING,
                List.of(employerId),
                jobPostId,
                null
        ));
    }

    /** 순번 변동 대기자 전원에게 보내는 휘발성 갱신 신호 이벤트를 만든다 (저장·FCM 없음). */
    @Override
    public void notifyQueueChanged(List<Long> memberIds, Long jobPostId) {
        publish(new NotificationDispatchEvent(
                NotificationType.QUEUE_UPDATE,
                memberIds,
                jobPostId,
                null
        ));
    }

    /** 퇴근 완료 근무의 근로자·구인자를 수신자로 하는 상호 평가 설문 요청 이벤트를 만든다. */
    @Override
    public void notifySurveyRequest(List<Long> memberIds, Long jobPostId) {
        publish(new NotificationDispatchEvent(
                NotificationType.SURVEY_REQUEST,
                memberIds,
                jobPostId,
                null
        ));
    }

    private void publish(NotificationDispatchEvent event) {
        try {
            eventPublisher.publishEvent(event);
        } catch (RuntimeException exception) {
            // 알림 이벤트 발행 실패는 신청·취소·승계 등 호출 도메인의 성공을 되돌리지 않는다.
            log.error("Failed to enqueue notification. type={}, jobPostId={}",
                    event.type(), event.jobPostId(), exception);
        }
    }
}
