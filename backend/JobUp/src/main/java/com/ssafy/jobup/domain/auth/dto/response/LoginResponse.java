package com.ssafy.jobup.domain.auth.dto.response;

public record LoginResponse (
        boolean isSigned,
        String accessToken,
        String refreshToken
) implements AuthResult {
}
