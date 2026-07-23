package com.ssafy.jobup.domain.auth.dto.response;

import com.ssafy.jobup.domain.auth.jwt.AuthTokens;

public record SignupResponse(
        AuthTokens tokens
) {
}
