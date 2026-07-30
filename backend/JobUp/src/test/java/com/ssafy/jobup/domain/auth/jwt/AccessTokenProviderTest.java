package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.global.security.AccessTokenVerifier;
import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.Date;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class AccessTokenProviderTest {

    private final JwtProperties properties = JwtTestSupport.properties();
    private final AccessTokenProvider provider =
            new AccessTokenProvider(JwtTestSupport.codec(), properties);

    @Test
    @DisplayName("access token의 subject는 memberId, role 클레임과 만료시간은 설정값대로 발급된다")
    void create_containsMemberIdAndRoleAndExpiration() {
        Long memberId = 1L;

        String accessToken = provider.create(memberId, MemberRole.WORKER);
        Claims claims = JwtTestSupport.codec().parse(accessToken, TokenType.ACCESS);

        assertThat(claims.getSubject()).isEqualTo(String.valueOf(memberId));
        assertThat(claims.get("role", String.class)).isEqualTo(MemberRole.WORKER.name());
        assertThat(claims.getExpiration()).isCloseTo(
                new Date(System.currentTimeMillis() + JwtTestSupport.ACCESS_TTL.toMillis()), 5_000);
    }

    @Test
    @DisplayName("access token에는 용도가 ACCESS로 박혀 있다")
    void create_carriesAccessTokenType() {
        String accessToken = provider.create(1L, MemberRole.WORKER);
        Claims claims = JwtTestSupport.codec().parse(accessToken, TokenType.ACCESS);

        assertThat(claims.get("type", String.class)).isEqualTo(TokenType.ACCESS.name());
    }

    @Test
    @DisplayName("access token을 만들고 검증하면 원래의 memberId와 role을 그대로 돌려받는다")
    void create_then_verify_returnsOriginalMemberIdAndRole() {
        Long memberId = 1L;

        String accessToken = provider.create(memberId, MemberRole.WORKER);
        AccessTokenVerifier.AccessTokenClaims claims = provider.verify(accessToken);

        assertThat(claims.memberId()).isEqualTo(memberId);
        assertThat(claims.role()).isEqualTo(MemberRole.WORKER.name());
    }

    /**
     * 권한 상승 회귀 테스트.
     * <p>
     * signup token 은 subject 가 providerUserId 고 role 클레임에 요청자가 고른 역할이 들어간다.
     * 카카오 sub 는 숫자 문자열이므로, 용도 검증이 없으면 가입하지 않고 /signup/verify 만 호출해
     * 얻은 토큰이 액세스 토큰으로 통과한다.
     */
    @Test
    @DisplayName("숫자 subject를 가진 signup token을 access token으로 검증하면 거부한다 (권한 상승 차단)")
    void verify_signupTokenWithNumericSubject_isRejected() {
        String signupTokenMimickingKakao = new SignupTokenProvider(JwtTestSupport.codec(), properties)
                .issue(OAuthProvider.KAKAO, "1234567890", "attacker@example.com", MemberRole.EMPLOYER);

        assertThatThrownBy(() -> provider.verify(signupTokenMimickingKakao))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("refresh token을 access token으로 검증하면 거부한다")
    void verify_refreshToken_isRejected() {
        String refreshToken = new RefreshTokenProvider(JwtTestSupport.codec(), properties)
                .issue(1L)
                .token();

        assertThatThrownBy(() -> provider.verify(refreshToken))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("만료된 access token을 검증하면 예외가 발생한다")
    void verify_expired_throwsException() {
        // 시계를 TTL 보다 더 과거로 고정해 발급하면 이미 만료된 토큰이 나온다.
        var expiredProvider = new AccessTokenProvider(
                JwtTestSupport.codecFrozenInPast(JwtTestSupport.ACCESS_TTL.plus(Duration.ofMinutes(1))),
                properties);
        String expiredAccessToken = expiredProvider.create(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(expiredAccessToken))
                .isInstanceOf(ExpiredAccessTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) access token을 검증하면 예외가 발생한다")
    void verify_invalidSignature_throwsException() {
        var otherKeyProvider = new AccessTokenProvider(
                JwtTestSupport.codec(JwtTestSupport.OTHER_SECRET),
                JwtTestSupport.properties(JwtTestSupport.OTHER_SECRET));
        String tokenSignedWithOtherKey = otherKeyProvider.create(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(tokenSignedWithOtherKey))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("형식이 잘못된 문자열을 access token으로 검증하면 예외가 발생한다")
    void verify_malformedToken_throwsException() {
        assertThatThrownBy(() -> provider.verify("this-is-not-a-jwt"))
                .isInstanceOf(InvalidAccessTokenException.class);
    }

    @Test
    @DisplayName("빈 문자열을 access token으로 검증하면 예외가 발생한다")
    void verify_blankToken_throwsException() {
        assertThatThrownBy(() -> provider.verify(""))
                .isInstanceOf(InvalidAccessTokenException.class);
    }
}
