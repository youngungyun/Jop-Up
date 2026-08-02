package com.ssafy.jobup.domain.notification.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * FCM 기기 토큰 등록·해제 요청이다.
 *
 * @param memberId 기존 API 계약 호환용 회원 ID. 생략할 수 있으며, 전달하면 JWT 회원과 일치해야 한다.
 * @param token Firebase Messaging이 해당 앱 설치본에 발급한 FCM 등록 토큰
 */
public record DeviceTokenRequest(
        Long memberId,
        @NotBlank String token
) {}
