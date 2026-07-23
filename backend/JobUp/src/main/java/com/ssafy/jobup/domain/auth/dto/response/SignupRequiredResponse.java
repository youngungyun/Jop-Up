package com.ssafy.jobup.domain.auth.dto.response;

public record SignupRequiredResponse(
        boolean isSigned,
        String signupToken
) implements AuthResult {
}
