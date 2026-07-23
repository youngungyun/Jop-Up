package com.ssafy.jobup.domain.auth.dto.response;

import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "회원 가입 결과 응답")
public record SignupResponse(
        @Schema(description = "발급된 액세스 토큰과 리프레시 토큰")
        AuthTokens tokens
) {
}
