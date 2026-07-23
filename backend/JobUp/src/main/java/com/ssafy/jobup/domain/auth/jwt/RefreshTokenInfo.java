package com.ssafy.jobup.domain.auth.jwt;

import java.time.Instant;

/**
 * 발급된 refresh token과 그 발급 시간, 만료 시간을 담는 VO.
 * 서비스 계층에서 토큰을 재파싱하지 않고도 발급/만료 시간을 알 수 있도록 사용한다.
 * @param token 발급된 refresh token
 * @param issuedAt 발급 시간
 * @param expiresAt 만료 시간
 */
public record RefreshTokenInfo(String token, Instant issuedAt, Instant expiresAt) {
}
