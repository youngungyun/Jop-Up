package com.ssafy.jobup.domain.notification.dto;

import com.ssafy.jobup.domain.notification.entity.MemberNotification;
import com.ssafy.jobup.domain.notification.entity.NotificationType;

import java.time.Instant;
import java.time.LocalDateTime;

/**
 * REST 조회와 SSE 실시간 이벤트가 공통으로 사용하는 알림 표현이다.
 * 같은 형식을 사용하면 클라이언트가 최초 조회와 실시간 수신을 동일한 모델로 처리할 수 있다.
 *
 * @param notificationId 알림 식별자이자 SSE 이벤트 ID
 * @param type 클라이언트 화면 분기와 아이콘 선택에 사용하는 알림 종류
 * @param title 사용자에게 노출할 제목
 * @param body 사용자에게 노출할 본문
 * @param jobPostId 관련 공고 ID. 알림 클릭 후 화면 이동에 사용하며 관련 공고가 없으면 null이다.
 * @param expiresAt 승계 제안 수락 마감시각. 시한이 없는 알림은 null이다.
 * @param createdAt 알림 생성시각
 * @param read 읽음 여부
 */
public record NotificationResponse(
        Long notificationId,
        NotificationType type,
        String title,
        String body,
        Long jobPostId,
        LocalDateTime expiresAt,
        Instant createdAt,
        boolean read
) {
    /** 저장 엔티티를 외부 응답 모델로 변환한다. readAt 존재 여부가 읽음 상태가 된다. */
    public static NotificationResponse from(MemberNotification notification) {
        return new NotificationResponse(
                notification.getId(),
                notification.getType(),
                notification.getTitle(),
                notification.getBody(),
                notification.getJobPostId(),
                notification.getExpiresAt(),
                notification.getCreatedAt(),
                notification.getReadAt() != null
        );
    }
}
