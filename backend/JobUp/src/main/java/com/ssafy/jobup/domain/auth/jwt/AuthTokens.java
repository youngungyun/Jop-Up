package com.ssafy.jobup.domain.auth.jwt;

public record AuthTokens(
        String accessToken,
        String refreshToken
) {
}
