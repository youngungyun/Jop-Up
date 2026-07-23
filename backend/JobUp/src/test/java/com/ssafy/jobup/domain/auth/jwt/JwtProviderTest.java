package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtProviderTest {

    private static final String SECRET = "test-secret-key-for-jwt-provider-unit-test-1234567890";
    private static final long ACCESS_TOKEN_EXPIRATION = 7_200_000L;
    private static final long REFRESH_TOKEN_EXPIRATION = 15_552_000_000L;
    private static final long SIGNUP_TOKEN_EXPIRATION = 1_800_000L;

    private final JwtProvider jwtProvider = new JwtProvider(
            SECRET, ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, SIGNUP_TOKEN_EXPIRATION);

    @Test
    @DisplayName("access token의 subject는 memberId, 만료시간은 설정값대로 발급된다")
    void createAccessToken_containsMemberIdAndExpiration() {
        Long memberId = 1L;

        String accessToken = jwtProvider.createAccessToken(memberId);
        Claims claims = parseWithTestKey(accessToken);

        assertThat(claims.getSubject()).isEqualTo(String.valueOf(memberId));
        assertThat(claims.getExpiration())
                .isCloseTo(new Date(System.currentTimeMillis() + ACCESS_TOKEN_EXPIRATION), 5_000);
    }

    @Test
    @DisplayName("refresh token의 subject는 memberId, 만료시간은 설정값대로 발급된다")
    void createRefreshToken_containsMemberIdAndExpiration() {
        Long memberId = 1L;

        RefreshTokenInfo refreshTokenInfo = jwtProvider.createRefreshToken(memberId);
        Claims claims = parseWithTestKey(refreshTokenInfo.token());

        assertThat(claims.getSubject()).isEqualTo(String.valueOf(memberId));
        assertThat(claims.getExpiration())
                .isCloseTo(new Date(System.currentTimeMillis() + REFRESH_TOKEN_EXPIRATION), 5_000);
    }

    @Test
    @DisplayName("refresh token 발급 시 반환되는 issuedAt/expiresAt이 토큰의 실제 클레임과 일치한다")
    void createRefreshToken_returnsMatchingIssuedAtAndExpiresAt() {
        Long memberId = 1L;

        RefreshTokenInfo refreshTokenInfo = jwtProvider.createRefreshToken(memberId);
        Claims claims = parseWithTestKey(refreshTokenInfo.token());

        assertThat(refreshTokenInfo.issuedAt().getEpochSecond())
                .isEqualTo(claims.getIssuedAt().toInstant().getEpochSecond());
        assertThat(refreshTokenInfo.expiresAt().getEpochSecond())
                .isEqualTo(claims.getExpiration().toInstant().getEpochSecond());
        assertThat(refreshTokenInfo.expiresAt())
                .isEqualTo(refreshTokenInfo.issuedAt().plusMillis(REFRESH_TOKEN_EXPIRATION));
    }

    @Test
    @DisplayName("signup token을 만들고 파싱하면 provider, providerUserId, email을 그대로 돌려받는다")
    void createSignupToken_then_parse_returnsOriginalClaims() {
        String providerUserId = "provider_user_id";
        String email = "test@example.com";

        String signupToken = jwtProvider.createSignupToken(OAuthProvider.KAKAO, providerUserId, email);
        SignupTokenClaims claims = jwtProvider.validateSignupToken(signupToken);

        assertThat(claims.provider()).isEqualTo(OAuthProvider.KAKAO);
        assertThat(claims.providerUserId()).isEqualTo(providerUserId);
        assertThat(claims.email()).isEqualTo(email);
    }

    @Test
    @DisplayName("signup token이 아닌 토큰(access token)을 파싱하면 예외가 발생한다")
    void validateSignupToken_missingTypeClaim_throwsException() {
        String accessToken = jwtProvider.createAccessToken(1L);

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(accessToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("email 클레임이 없는 signup token을 파싱하면 예외가 발생한다")
    void validateSignupToken_missingEmailClaim_throwsException() {
        String signupTokenWithoutEmail = jwtProvider.createSignupToken(OAuthProvider.KAKAO, "provider_user_id", null);

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(signupTokenWithoutEmail))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("만료된 signup token을 파싱하면 예외가 발생한다")
    void validateSignupToken_expired_throwsException() {
        JwtProvider expiredTokenProvider = new JwtProvider(
                SECRET, ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, -1_000L);
        String expiredSignupToken = expiredTokenProvider.createSignupToken(
                OAuthProvider.KAKAO, "provider_user_id", "test@example.com");

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(expiredSignupToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) signup token을 파싱하면 예외가 발생한다")
    void validateSignupToken_invalidSignature_throwsException() {
        JwtProvider otherKeyProvider = new JwtProvider(
                "other-secret-key-that-is-also-long-enough-1234567890",
                ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, SIGNUP_TOKEN_EXPIRATION);
        String tokenSignedWithOtherKey = otherKeyProvider.createSignupToken(
                OAuthProvider.KAKAO, "provider_user_id", "test@example.com");

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(tokenSignedWithOtherKey))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    private Claims parseWithTestKey(String token) {
        SecretKey key = Keys.hmacShaKeyFor(SECRET.getBytes(StandardCharsets.UTF_8));
        return Jwts.parser()
                .verifyWith(key)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }
}
