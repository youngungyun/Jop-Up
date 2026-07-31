package com.ssafy.jobup.domain.auth.jwt;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;

/**
 * JWT 테스트용 픽스처.
 * <p>
 * 만료를 흉내내기 위해 음수 만료시간을 주는 대신, 시계를 과거로 고정한 코덱으로 토큰을 발급한다.
 */
public final class JwtTestSupport {

    public static final String SECRET = "test-secret-key-for-jwt-provider-unit-test-1234567890";
    public static final String OTHER_SECRET = "other-secret-key-that-is-also-long-enough-1234567890";

    public static final Duration ACCESS_TTL = Duration.ofHours(2);
    public static final Duration REFRESH_TTL = Duration.ofDays(180);
    public static final Duration SIGNUP_TTL = Duration.ofMinutes(30);

    private JwtTestSupport() {
    }

    public static JwtProperties properties() {
        return properties(SECRET);
    }

    public static JwtProperties properties(String secret) {
        return new JwtProperties(
                secret,
                new JwtProperties.TokenPolicy(ACCESS_TTL),
                new JwtProperties.TokenPolicy(REFRESH_TTL),
                new JwtProperties.TokenPolicy(SIGNUP_TTL)
        );
    }

    /** 현재 시각을 쓰는 코덱. */
    public static JwtCodec codec() {
        return new JwtCodec(properties(), Clock.systemUTC());
    }

    public static JwtCodec codec(String secret) {
        return new JwtCodec(properties(secret), Clock.systemUTC());
    }

    /**
     * 시계를 {@code ago} 만큼 과거로 고정한 코덱.
     * TTL 보다 큰 값을 주면 여기서 발급한 토큰은 이미 만료된 상태가 된다.
     */
    public static JwtCodec codecFrozenInPast(Duration ago) {
        return new JwtCodec(properties(), fixedClock(Instant.now().minus(ago)));
    }

    public static Clock fixedClock(Instant instant) {
        return Clock.fixed(instant, ZoneOffset.UTC);
    }
}
