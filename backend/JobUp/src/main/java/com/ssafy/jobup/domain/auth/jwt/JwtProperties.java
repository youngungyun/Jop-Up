package com.ssafy.jobup.domain.auth.jwt;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;

/**
 * 자체 발급 JWT 설정.
 * <p>
 * 중첩 record 로 기존 프로퍼티 키(jwt.access-token.expiration 등)를 그대로 바인딩한다.
 * Duration 의 기본 단위가 밀리초이므로 {@code 7200000} 은 여전히 2시간이다.
 */
@ConfigurationProperties(prefix = "jwt")
public record JwtProperties(
        String secret,
        TokenPolicy accessToken,
        TokenPolicy refreshToken,
        TokenPolicy signupToken
) {

    public record TokenPolicy(Duration expiration) {
    }
}
