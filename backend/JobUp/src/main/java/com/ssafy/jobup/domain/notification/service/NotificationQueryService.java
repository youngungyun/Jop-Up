package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.notification.dto.NotificationListResponse;
import com.ssafy.jobup.domain.notification.dto.NotificationResponse;
import com.ssafy.jobup.domain.notification.entity.MemberNotification;
import com.ssafy.jobup.domain.notification.repository.MemberNotificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.NoSuchElementException;

/**
 * 저장된 알림의 목록 조회, SSE 재연결 복구, 읽음 상태 변경을 담당한다.
 * 조회 기능은 기본적으로 읽기 전용 트랜잭션을 사용하고 상태 변경 메서드만 별도 쓰기
 * 트랜잭션을 선언한다.
 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class NotificationQueryService {

    private final MemberNotificationRepository notificationRepository;

    /**
     * 회원의 최신 알림과 전체 미읽음 개수를 반환한다.
     * 과도한 조회를 막기 위해 요청 limit은 1~100 범위로 보정한다.
     */
    public NotificationListResponse getNotifications(Long memberId, int limit) {
        int safeLimit = Math.max(1, Math.min(limit, 100));
        List<NotificationResponse> notifications = notificationRepository
                .findAllByMemberIdOrderByCreatedAtDesc(memberId, PageRequest.of(0, safeLimit))
                .stream()
                .map(NotificationResponse::from)
                .toList();
        return new NotificationListResponse(
                notifications,
                notificationRepository.countByMemberIdAndReadAtIsNull(memberId)
        );
    }

    /**
     * SSE 재연결 시 클라이언트가 마지막으로 받은 이벤트 이후의 알림을 반환한다.
     * 최초 연결처럼 Last-Event-ID가 없으면 과거 전체를 밀어 보내지 않고 빈 목록을 반환한다.
     */
    public List<NotificationResponse> getMissedNotifications(Long memberId, Long lastEventId) {
        if (lastEventId == null) {
            return List.of();
        }
        return notificationRepository.findByMemberIdAndIdGreaterThanOrderByIdAsc(memberId, lastEventId)
                .stream()
                .map(NotificationResponse::from)
                .toList();
    }

    /** 회원 소유 알림 한 건을 읽음 처리한다. 다른 회원의 알림 ID면 존재하지 않는 것으로 처리한다. */
    @Transactional
    public void markRead(Long memberId, Long notificationId) {
        MemberNotification notification = notificationRepository
                .findByIdAndMemberId(notificationId, memberId)
                .orElseThrow(() -> new NoSuchElementException("알림을 찾을 수 없습니다."));
        notification.markRead(Instant.now());
    }

    /** 회원의 모든 미읽음 알림을 현재 시각으로 일괄 읽음 처리한다. */
    @Transactional
    public void markAllRead(Long memberId) {
        notificationRepository.markAllRead(memberId, Instant.now());
    }
}
