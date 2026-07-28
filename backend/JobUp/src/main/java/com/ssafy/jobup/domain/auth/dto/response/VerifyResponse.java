package com.ssafy.jobup.domain.auth.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "회원가입 전 OAuth 검증 성공 후 Signup Token 발급 DTO")
public record VerifyResponse(
        String signupToken
) {
}
