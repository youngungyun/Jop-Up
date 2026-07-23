package com.ssafy.jobup.domain.auth.dto.response;

import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "로그인 성공 응답")
public record LoginResponse (
        @Schema(description = "기존 회원 여부(항상 true)")
        boolean isSigned,

        @Schema(description = "발급된 액세스 토큰과 리프레시 토큰")
        AuthTokens tokens
) implements AuthResult {
}
