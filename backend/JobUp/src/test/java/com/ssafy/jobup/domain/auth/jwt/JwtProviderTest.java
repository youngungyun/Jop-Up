package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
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
    @DisplayName("access token의 subject는 memberId, role 클레임과 만료시간은 설정값대로 발급된다")
    void createAccessToken_containsMemberIdAndRoleAndExpiration() {
        Long memberId = 1L;

        String accessToken = jwtProvider.createAccessToken(memberId, MemberRole.WORKER);
        Claims claims = parseWithTestKey(accessToken);

        assertThat(claims.getSubject()).isEqualTo(String.valueOf(memberId));
        assertThat(claims.get("role", String.class)).isEqualTo(MemberRole.WORKER.name());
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
    @DisplayName("signup token을 만들고 파싱하면 provider, providerUserId, email, role을 그대로 돌려받는다")
    void createSignupToken_then_parse_returnsOriginalClaims() {
        String providerUserId = "provider_user_id";
        String email = "test@example.com";

        String signupToken = jwtProvider.createSignupToken(OAuthProvider.KAKAO, providerUserId, email, MemberRole.WORKER);
        SignupTokenClaims claims = jwtProvider.validateSignupToken(signupToken);

        assertThat(claims.provider()).isEqualTo(OAuthProvider.KAKAO);
        assertThat(claims.providerUserId()).isEqualTo(providerUserId);
        assertThat(claims.email()).isEqualTo(email);
        assertThat(claims.role()).isEqualTo(MemberRole.WORKER);
    }

    @Test
    @DisplayName("signup token이 아닌 토큰(access token)을 파싱하면 예외가 발생한다")
    void validateSignupToken_missingTypeClaim_throwsException() {
        String accessToken = jwtProvider.createAccessToken(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(accessToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("email 클레임이 없는 signup token을 파싱하면 예외가 발생한다")
    void validateSignupToken_missingEmailClaim_throwsException() {
        String signupTokenWithoutEmail = jwtProvider.createSignupToken(
                OAuthProvider.KAKAO, "provider_user_id", null, MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(signupTokenWithoutEmail))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("만료된 signup token을 파싱하면 예외가 발생한다")
    void validateSignupToken_expired_throwsException() {
        JwtProvider expiredTokenProvider = new JwtProvider(
                SECRET, ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, -1_000L);
        String expiredSignupToken = expiredTokenProvider.createSignupToken(
                OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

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
                OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateSignupToken(tokenSignedWithOtherKey))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("access token을 만들고 검증하면 원래의 memberId와 role을 그대로 돌려받는다")
    void createAccessToken_then_validate_returnsOriginalMemberIdAndRole() {
        Long memberId = 1L;

        String accessToken = jwtProvider.createAccessToken(memberId, MemberRole.WORKER);
        JwtProvider.AccessTokenClaims claims = jwtProvider.validateAccessToken(accessToken);

        assertThat(claims.memberId()).isEqualTo(memberId);
        assertThat(claims.role()).isEqualTo(MemberRole.WORKER.name());
    }

    @Test
    @DisplayName("access token이 아닌 토큰(signup token)을 검증하면 예외가 발생한다")
    void validateAccessToken_signupToken_throwsException() {
        String signupToken = jwtProvider.createSignupToken(
                OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateAccessToken(signupToken))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("만료된 access token을 검증하면 예외가 발생한다")
    void validateAccessToken_expired_throwsException() {
        JwtProvider expiredTokenProvider = new JwtProvider(
                SECRET, -1_000L, REFRESH_TOKEN_EXPIRATION, SIGNUP_TOKEN_EXPIRATION);
        String expiredAccessToken = expiredTokenProvider.createAccessToken(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateAccessToken(expiredAccessToken))
                .isInstanceOf(ExpiredAccessTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) access token을 검증하면 예외가 발생한다")
    void validateAccessToken_invalidSignature_throwsException() {
        JwtProvider otherKeyProvider = new JwtProvider(
                "other-secret-key-that-is-also-long-enough-1234567890",
                ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, SIGNUP_TOKEN_EXPIRATION);
        String tokenSignedWithOtherKey = otherKeyProvider.createAccessToken(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> jwtProvider.validateAccessToken(tokenSignedWithOtherKey))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("형식이 잘못된 문자열을 access token으로 검증하면 예외가 발생한다")
    void validateAccessToken_malformedToken_throwsException() {
        assertThatThrownBy(() -> jwtProvider.validateAccessToken("this-is-not-a-jwt"))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("빈 문자열을 access token으로 검증하면 예외가 발생한다")
    void validateAccessToken_blankToken_throwsException() {
        assertThatThrownBy(() -> jwtProvider.validateAccessToken(""))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("refresh token을 만들고 검증하면 원래의 memberId를 그대로 돌려받는다")
    void createRefreshToken_then_validate_returnsOriginalMemberId() {
        Long memberId = 1L;

        RefreshTokenInfo refreshTokenInfo = jwtProvider.createRefreshToken(memberId);
        Long validatedMemberId = jwtProvider.validateRefreshToken(refreshTokenInfo.token());

        assertThat(validatedMemberId).isEqualTo(memberId);
    }

    @Test
    @DisplayName("만료된 refresh token을 검증하면 예외가 발생한다")
    void validateRefreshToken_expired_throwsException() {
        JwtProvider expiredTokenProvider = new JwtProvider(
                SECRET, ACCESS_TOKEN_EXPIRATION, -1_000L, SIGNUP_TOKEN_EXPIRATION);
        RefreshTokenInfo expiredRefreshToken = expiredTokenProvider.createRefreshToken(1L);

        assertThatThrownBy(() -> jwtProvider.validateRefreshToken(expiredRefreshToken.token()))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) refresh token을 검증하면 예외가 발생한다")
    void validateRefreshToken_invalidSignature_throwsException() {
        JwtProvider otherKeyProvider = new JwtProvider(
                "other-secret-key-that-is-also-long-enough-1234567890",
                ACCESS_TOKEN_EXPIRATION, REFRESH_TOKEN_EXPIRATION, SIGNUP_TOKEN_EXPIRATION);
        RefreshTokenInfo tokenSignedWithOtherKey = otherKeyProvider.createRefreshToken(1L);

        assertThatThrownBy(() -> jwtProvider.validateRefreshToken(tokenSignedWithOtherKey.token()))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("형식이 잘못된 문자열을 refresh token으로 검증하면 예외가 발생한다")
    void validateRefreshToken_malformedToken_throwsException() {
        assertThatThrownBy(() -> jwtProvider.validateRefreshToken("this-is-not-a-jwt"))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("subject가 숫자가 아닌 refresh token을 검증하면 예외가 발생한다")
    void validateRefreshToken_nonNumericSubject_throwsException() {
        String tokenWithNonNumericSubject = buildTokenWithSubject("not-a-member-id", REFRESH_TOKEN_EXPIRATION);

        assertThatThrownBy(() -> jwtProvider.validateRefreshToken(tokenWithNonNumericSubject))
                .isInstanceOf(InvalidTokenException.class);
    }

    private String buildTokenWithSubject(String subject, long expirationMillis) {
        SecretKey key = Keys.hmacShaKeyFor(SECRET.getBytes(StandardCharsets.UTF_8));
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(subject)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusMillis(expirationMillis)))
                .signWith(key)
                .compact();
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
