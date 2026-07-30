package com.ssafy.jobup.domain.auth.jwt;

import java.time.Instant;

/**
 * 서명된 토큰과 그 발급/만료 시각.
 * 호출자가 토큰을 재파싱하지 않고도 시각을 알 수 있게 한다.
 */
public record SignedToken(String token, Instant issuedAt, Instant expiresAt) {
}
