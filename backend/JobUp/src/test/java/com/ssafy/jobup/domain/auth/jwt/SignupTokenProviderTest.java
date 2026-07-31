package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.HashMap;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class SignupTokenProviderTest {

    private static final String PROVIDER_USER_ID = "provider_user_id";
    private static final String EMAIL = "test@example.com";

    private final JwtProperties properties = JwtTestSupport.properties();
    private final SignupTokenProvider provider =
            new SignupTokenProvider(JwtTestSupport.codec(), properties);

    @Test
    @DisplayName("signup token을 만들고 파싱하면 provider, providerUserId, email, role을 그대로 돌려받는다")
    void issue_then_verify_returnsOriginalClaims() {
        String signupToken = provider.issue(OAuthProvider.KAKAO, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);
        SignupTokenClaims claims = provider.verify(signupToken);

        assertThat(claims.provider()).isEqualTo(OAuthProvider.KAKAO);
        assertThat(claims.providerUserId()).isEqualTo(PROVIDER_USER_ID);
        assertThat(claims.email()).isEqualTo(EMAIL);
        assertThat(claims.role()).isEqualTo(MemberRole.WORKER);
    }

    @Test
    @DisplayName("signup token에는 용도가 SIGNUP으로 박혀 있다")
    void issue_carriesSignupTokenType() {
        String signupToken = provider.issue(OAuthProvider.KAKAO, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);
        Claims claims = JwtTestSupport.codec().parse(signupToken, TokenType.SIGNUP);

        assertThat(claims.get("type", String.class)).isEqualTo(TokenType.SIGNUP.name());
    }

    @Test
    @DisplayName("access token을 signup token으로 파싱하면 거부한다")
    void verify_accessToken_isRejected() {
        String accessToken = new AccessTokenProvider(JwtTestSupport.codec(), properties)
                .create(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(accessToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("refresh token을 signup token으로 파싱하면 거부한다")
    void verify_refreshToken_isRejected() {
        String refreshToken = new RefreshTokenProvider(JwtTestSupport.codec(), properties)
                .issue(1L)
                .token();

        assertThatThrownBy(() -> provider.verify(refreshToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("email 클레임이 없는 signup token을 파싱하면 예외가 발생한다")
    void verify_missingEmailClaim_throwsException() {
        // Map.of 는 null 값을 허용하지 않으므로 클레임을 직접 조립한다.
        Map<String, Object> claimsWithoutEmail = new HashMap<>();
        claimsWithoutEmail.put("provider", OAuthProvider.KAKAO.name());
        claimsWithoutEmail.put("role", MemberRole.WORKER.name());

        String signupTokenWithoutEmail = JwtTestSupport.codec()
                .sign(PROVIDER_USER_ID, JwtTestSupport.SIGNUP_TTL, TokenType.SIGNUP, claimsWithoutEmail)
                .token();

        assertThatThrownBy(() -> provider.verify(signupTokenWithoutEmail))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("만료된 signup token을 파싱하면 예외가 발생한다")
    void verify_expired_throwsException() {
        var expiredProvider = new SignupTokenProvider(
                JwtTestSupport.codecFrozenInPast(JwtTestSupport.SIGNUP_TTL.plus(Duration.ofMinutes(1))),
                properties);
        String expiredSignupToken = expiredProvider.issue(
                OAuthProvider.KAKAO, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(expiredSignupToken))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) signup token을 파싱하면 예외가 발생한다")
    void verify_invalidSignature_throwsException() {
        var otherKeyProvider = new SignupTokenProvider(
                JwtTestSupport.codec(JwtTestSupport.OTHER_SECRET),
                JwtTestSupport.properties(JwtTestSupport.OTHER_SECRET));
        String tokenSignedWithOtherKey = otherKeyProvider.issue(
                OAuthProvider.KAKAO, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(tokenSignedWithOtherKey))
                .isInstanceOf(InvalidSignupTokenException.class);
    }

    @Test
    @DisplayName("알 수 없는 role 값이 담긴 signup token을 파싱하면 예외가 발생한다")
    void verify_unknownRole_throwsException() {
        String tokenWithUnknownRole = JwtTestSupport.codec()
                .sign(PROVIDER_USER_ID, JwtTestSupport.SIGNUP_TTL, TokenType.SIGNUP, Map.of(
                        "provider", OAuthProvider.KAKAO.name(),
                        "email", EMAIL,
                        "role", "NOT_A_ROLE"
                ))
                .token();

        assertThatThrownBy(() -> provider.verify(tokenWithUnknownRole))
                .isInstanceOf(InvalidSignupTokenException.class);
    }
}
