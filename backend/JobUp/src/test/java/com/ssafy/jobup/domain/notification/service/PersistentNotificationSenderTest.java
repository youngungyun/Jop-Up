package com.ssafy.jobup.domain.notification.service;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.context.ApplicationEventPublisher;

import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class PersistentNotificationSenderTest {

    @Mock
    private ApplicationEventPublisher eventPublisher;

    @InjectMocks
    private PersistentNotificationSender notificationSender;

    @Test
    @DisplayName("승계 제안을 단일 대기자 대상 이벤트로 변환한다")
    void notifySuccessionOffer_publishesExpectedEvent() {
        LocalDateTime expiresAt = LocalDateTime.of(2026, 8, 2, 20, 0);

        notificationSender.notifySuccessionOffer(7L, 10L, expiresAt);

        NotificationDispatchEvent event = publishedEvent();
        assertThat(event.type()).isEqualTo(
                com.ssafy.jobup.domain.notification.entity.NotificationType.SUCCESSION_OFFER);
        assertThat(event.memberIds()).containsExactly(7L);
        assertThat(event.jobPostId()).isEqualTo(10L);
        assertThat(event.expiresAt()).isEqualTo(expiresAt);
    }

    @Test
    @DisplayName("공고 취소를 확정자와 대기자 목록 대상 이벤트로 변환한다")
    void notifyJobPostCanceled_publishesExpectedEvent() {
        notificationSender.notifyJobPostCanceled(List.of(3L, 4L), 10L);

        NotificationDispatchEvent event = publishedEvent();
        assertThat(event.type()).isEqualTo(
                com.ssafy.jobup.domain.notification.entity.NotificationType.JOB_POST_CANCELED);
        assertThat(event.memberIds()).containsExactly(3L, 4L);
        assertThat(event.jobPostId()).isEqualTo(10L);
        assertThat(event.expiresAt()).isNull();
    }

    @Test
    @DisplayName("미충원 경고를 공고 소유 구인자 대상 이벤트로 변환한다")
    void notifyUnfilledWarning_publishesExpectedEvent() {
        notificationSender.notifyUnfilledWarning(2L, 10L);

        NotificationDispatchEvent event = publishedEvent();
        assertThat(event.type()).isEqualTo(
                com.ssafy.jobup.domain.notification.entity.NotificationType.UNFILLED_WARNING);
        assertThat(event.memberIds()).containsExactly(2L);
        assertThat(event.jobPostId()).isEqualTo(10L);
        assertThat(event.expiresAt()).isNull();
    }

    @Test
    @DisplayName("알림 큐잉 실패를 호출한 도메인으로 전파하지 않는다")
    void notify_publishFailure_doesNotPropagate() {
        doThrow(new IllegalStateException("broker unavailable"))
                .when(eventPublisher)
                .publishEvent(org.mockito.ArgumentMatchers.any(NotificationDispatchEvent.class));

        assertThatCode(() -> notificationSender.notifyUnfilledWarning(1L, 10L))
                .doesNotThrowAnyException();
    }

    private NotificationDispatchEvent publishedEvent() {
        ArgumentCaptor<NotificationDispatchEvent> captor =
                ArgumentCaptor.forClass(NotificationDispatchEvent.class);
        verify(eventPublisher).publishEvent(captor.capture());
        return captor.getValue();
    }
}
