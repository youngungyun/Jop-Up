package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.notification.entity.NotificationType;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 도메인 트랜잭션과 실제 알림 발송을 분리하기 위한 내부 애플리케이션 이벤트이다.
 *
 * @param type 발송할 알림 종류
 * @param memberIds 도메인이 계산한 수신 회원 목록
 * @param jobPostId 문구 생성에 필요한 공고 ID
 * @param expiresAt 승계 제안 마감시각. 시한이 없는 알림은 null이다.
 */
public record NotificationDispatchEvent(
        NotificationType type,
        List<Long> memberIds,
        Long jobPostId,
        LocalDateTime expiresAt
) {
    public NotificationDispatchEvent {
        // 호출자가 이후 원본 목록을 변경해 비동기 처리 결과가 달라지는 일을 방지한다.
        memberIds = List.copyOf(memberIds);
    }
}
