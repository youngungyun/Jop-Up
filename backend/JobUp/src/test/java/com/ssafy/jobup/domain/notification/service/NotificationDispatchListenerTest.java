package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.notification.dto.NotificationResponse;
import com.ssafy.jobup.domain.notification.entity.MemberNotification;
import com.ssafy.jobup.domain.notification.entity.NotificationType;
import com.ssafy.jobup.domain.notification.push.PushNotificationGateway;
import com.ssafy.jobup.domain.notification.repository.MemberNotificationRepository;
import com.ssafy.jobup.domain.notification.sse.NotificationSseService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class NotificationDispatchListenerTest {

    @Mock
    private JobPostRepository jobPostRepository;

    @Mock
    private MemberNotificationRepository notificationRepository;

    @Mock
    private PushNotificationGateway pushNotificationGateway;

    @Mock
    private NotificationSseService notificationSseService;

    @InjectMocks
    private NotificationDispatchListener listener;

    @Test
    @DisplayName("알림을 저장한 뒤 SSE와 FCM 양쪽으로 전달한다")
    void dispatch_persistsAndDeliversBothChannels() {
        JobPost jobPost = jobPost();
        given(jobPostRepository.findById(10L)).willReturn(Optional.of(jobPost));
        given(notificationRepository.saveAndFlush(
                org.mockito.ArgumentMatchers.any(MemberNotification.class)))
                .willAnswer(invocation -> persisted(invocation.getArgument(0)));

        listener.dispatch(new NotificationDispatchEvent(
                NotificationType.SUCCESSION_OFFER,
                List.of(1L),
                10L,
                LocalDateTime.now().plusMinutes(10)
        ));

        verify(notificationSseService).send(
                org.mockito.ArgumentMatchers.eq(1L),
                org.mockito.ArgumentMatchers.any(NotificationResponse.class));
        verify(pushNotificationGateway).send(
                org.mockito.ArgumentMatchers.eq(1L),
                org.mockito.ArgumentMatchers.any(NotificationResponse.class));
    }

    @Test
    @DisplayName("푸시 채널 실패를 도메인 호출부로 전파하지 않는다")
    void dispatch_pushFailure_doesNotPropagate() {
        JobPost jobPost = jobPost();
        given(jobPostRepository.findById(10L)).willReturn(Optional.of(jobPost));
        given(notificationRepository.saveAndFlush(
                org.mockito.ArgumentMatchers.any(MemberNotification.class)))
                .willAnswer(invocation -> persisted(invocation.getArgument(0)));
        org.mockito.Mockito.doThrow(new IllegalStateException("FCM unavailable"))
                .when(pushNotificationGateway)
                .send(org.mockito.ArgumentMatchers.eq(1L),
                        org.mockito.ArgumentMatchers.any(NotificationResponse.class));

        assertThatCode(() -> listener.dispatch(new NotificationDispatchEvent(
                NotificationType.UNFILLED_WARNING,
                List.of(1L),
                10L,
                null
        ))).doesNotThrowAnyException();
    }

    private JobPost jobPost() {
        JobPost jobPost = JobPost.builder()
                .employerId(2L)
                .title("물류센터 포장")
                .description("포장 업무")
                .workStartAt(LocalDateTime.now().plusDays(2))
                .workEndAt(LocalDateTime.now().plusDays(2).plusHours(4))
                .pay(50000)
                .addressBase("광주광역시")
                .addressDetail("1층")
                .bcode("1234567890")
                .sigunguCode("29155")
                .sido("광주광역시")
                .sigungu("남구")
                .recruitCount(2)
                .applicationDeadline(LocalDateTime.now().plusDays(1))
                .build();
        ReflectionTestUtils.setField(jobPost, "id", 10L);
        return jobPost;
    }

    private MemberNotification persisted(MemberNotification notification) {
        ReflectionTestUtils.setField(notification, "id", 100L);
        ReflectionTestUtils.setField(notification, "createdAt", Instant.now());
        return notification;
    }
}
