package com.ssafy.jobup.domain.auth.dto.response;

public record SignupRequiredResponse(
        String signupToken
) implements AuthResult {
}
