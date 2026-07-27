package com.ssafy.jobup.domain.auth.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "리프레시 응답 DTO")
public record RefreshResponse(
        @Schema(description = "재발급한 액세스 토큰")
        String accessToken
) {
}
