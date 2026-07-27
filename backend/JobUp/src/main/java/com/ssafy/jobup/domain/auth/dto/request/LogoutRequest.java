package com.ssafy.jobup.domain.auth.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "로그아웃 요청 DTO")
public record LogoutRequest(
        @Schema(description = "리프레시 토큰")
        String refreshToken
) {
}
