package com.ssafy.jobup.domain.auth.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "기존 회원 아닐 시 추가 정보 요청 응답")
public record SignupRequiredResponse(

        @Schema(description = "기존 회원 여부 (항상 false)")
        boolean isSigned,

        @Schema(description = "회원 가입용 토큰")
        String signupToken
) implements AuthResult {
}
