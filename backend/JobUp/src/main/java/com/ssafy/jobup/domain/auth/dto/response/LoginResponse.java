package com.ssafy.jobup.domain.auth.dto.response;

import com.ssafy.jobup.domain.auth.jwt.AuthTokens;

public record LoginResponse (
        boolean isSigned,
        AuthTokens tokens
) implements AuthResult {
}
