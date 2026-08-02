package com.ssafy.jobup.domain.notification.controller;

import com.ssafy.jobup.domain.notification.dto.NotificationListResponse;
import com.ssafy.jobup.domain.notification.service.NotificationQueryService;
import com.ssafy.jobup.domain.notification.sse.NotificationSseService;
import com.ssafy.jobup.global.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

/**
 * 알림 내역 조회·읽음 처리와 SSE 실시간 스트림을 제공하는 회원용 API이다.
 *
 * <p>모든 엔드포인트는 JWT 인증 회원을 기준으로 처리한다. 클라이언트가 memberId를
 * 임의로 전달하지 않으므로 다른 회원의 알림을 조회하거나 읽음 처리할 수 없다.</p>
 */
@RestController
@RequestMapping("/api/notifications")
@RequiredArgsConstructor
public class NotificationController {

    private final NotificationQueryService notificationQueryService;
    private final NotificationSseService notificationSseService;

    /** 최근 알림 목록과 전체 읽지 않은 알림 개수를 함께 반환한다. */
    @GetMapping
    public NotificationListResponse getNotifications(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(defaultValue = "50") int limit
    ) {
        return notificationQueryService.getNotifications(principal.memberId(), limit);
    }

    /**
     * 회원별 SSE 연결을 연다.
     * Last-Event-ID가 있으면 연결이 끊긴 동안 저장된 이후 알림을 순서대로 재전송한다.
     */
    @GetMapping(value = "/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter stream(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestHeader(name = "Last-Event-ID", required = false) Long lastEventId
    ) {
        return notificationSseService.connect(principal.memberId(), lastEventId);
    }

    /** 특정 알림 한 건을 읽음 처리한다. 소유권은 회원 ID와 알림 ID를 함께 조회해 검증한다. */
    @PatchMapping("/{notificationId}/read")
    public void markRead(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long notificationId
    ) {
        notificationQueryService.markRead(principal.memberId(), notificationId);
    }

    /** 현재 회원의 읽지 않은 알림을 한 번의 UPDATE 쿼리로 모두 읽음 처리한다. */
    @PatchMapping("/read-all")
    public void markAllRead(@AuthenticationPrincipal UserPrincipal principal) {
        notificationQueryService.markAllRead(principal.memberId());
    }
}
