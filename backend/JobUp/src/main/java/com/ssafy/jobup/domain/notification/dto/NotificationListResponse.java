package com.ssafy.jobup.domain.notification.dto;

import java.util.List;

/**
 * 알림 화면을 한 번에 그리기 위한 목록 응답이다.
 *
 * @param notifications 최신순 알림 목록
 * @param unreadCount 조회 제한과 무관한 전체 미읽음 개수. 하단 탭 배지 표시에 사용한다.
 */
public record NotificationListResponse(
        List<NotificationResponse> notifications,
        long unreadCount
) {}
