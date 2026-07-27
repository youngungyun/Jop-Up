package com.ssafy.jobup.domain.auth.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "리프레시 요청 DTO")
public record RefreshRequest(
        @Schema(description = "리프레시 토큰")
        String refreshToken
) {
}
