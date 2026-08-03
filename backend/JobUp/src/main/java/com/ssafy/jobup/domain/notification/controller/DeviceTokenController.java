package com.ssafy.jobup.domain.notification.controller;

import com.ssafy.jobup.domain.notification.dto.DeviceTokenRequest;
import com.ssafy.jobup.domain.notification.service.DeviceTokenService;
import com.ssafy.jobup.global.security.UserPrincipal;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/**
 * 로그인한 회원의 기기와 FCM 토큰을 연결하거나 해제하는 API이다.
 *
 * <p>요청 본문의 memberId는 기존 계약과의 호환을 위해 받지만, 실제 소유자는 JWT에서
 * 추출한 회원 ID로 결정한다. 따라서 다른 회원 ID를 본문에 넣어 토큰을 탈취하거나
 * 해제하는 요청은 403으로 차단한다.</p>
 */
@RestController
@RequestMapping("/api/device-tokens")
@RequiredArgsConstructor
public class DeviceTokenController {

    private final DeviceTokenService deviceTokenService;

    /** 로그인 직후, 앱 재실행 또는 FCM 토큰 갱신 시 현재 토큰을 등록한다. */
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public void register(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody DeviceTokenRequest request
    ) {
        verifyOwner(principal.memberId(), request.memberId());
        deviceTokenService.register(principal.memberId(), request.token());
    }

    /** 로그아웃 전에 현재 회원과 기기 토큰의 연결을 해제한다. */
    @DeleteMapping
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void unregister(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody DeviceTokenRequest request
    ) {
        verifyOwner(principal.memberId(), request.memberId());
        deviceTokenService.unregister(principal.memberId(), request.token());
    }

    private void verifyOwner(Long authenticatedMemberId, Long requestedMemberId) {
        // memberId 생략은 허용하지만, 전달했다면 JWT 회원과 반드시 일치해야 한다.
        if (requestedMemberId != null && !authenticatedMemberId.equals(requestedMemberId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "다른 회원의 토큰은 변경할 수 없습니다.");
        }
    }
}
