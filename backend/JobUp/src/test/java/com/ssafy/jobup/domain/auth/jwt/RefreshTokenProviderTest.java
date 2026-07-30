package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.Date;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class RefreshTokenProviderTest {

    private final JwtProperties properties = JwtTestSupport.properties();
    private final RefreshTokenProvider provider =
            new RefreshTokenProvider(JwtTestSupport.codec(), properties);

    @Test
    @DisplayName("refresh token의 subject는 memberId, 만료시간은 설정값대로 발급된다")
    void issue_containsMemberIdAndExpiration() {
        Long memberId = 1L;

        RefreshTokenInfo refreshTokenInfo = provider.issue(memberId);
        Claims claims = JwtTestSupport.codec().parse(refreshTokenInfo.token(), TokenType.REFRESH);

        assertThat(claims.getSubject()).isEqualTo(String.valueOf(memberId));
        assertThat(claims.getExpiration()).isCloseTo(
                new Date(System.currentTimeMillis() + JwtTestSupport.REFRESH_TTL.toMillis()), 5_000);
    }

    @Test
    @DisplayName("refresh token 발급 시 반환되는 issuedAt/expiresAt이 토큰의 실제 클레임과 일치한다")
    void issue_returnsMatchingIssuedAtAndExpiresAt() {
        RefreshTokenInfo refreshTokenInfo = provider.issue(1L);
        Claims claims = JwtTestSupport.codec().parse(refreshTokenInfo.token(), TokenType.REFRESH);

        assertThat(refreshTokenInfo.issuedAt().getEpochSecond())
                .isEqualTo(claims.getIssuedAt().toInstant().getEpochSecond());
        assertThat(refreshTokenInfo.expiresAt().getEpochSecond())
                .isEqualTo(claims.getExpiration().toInstant().getEpochSecond());
        assertThat(refreshTokenInfo.expiresAt())
                .isEqualTo(refreshTokenInfo.issuedAt().plus(JwtTestSupport.REFRESH_TTL));
    }

    @Test
    @DisplayName("refresh token을 만들고 검증하면 원래의 memberId를 그대로 돌려받는다")
    void issue_then_verify_returnsOriginalMemberId() {
        Long memberId = 1L;

        RefreshTokenInfo refreshTokenInfo = provider.issue(memberId);

        assertThat(provider.verify(refreshTokenInfo.token())).isEqualTo(memberId);
    }

    @Test
    @DisplayName("access token을 refresh token으로 검증하면 거부한다")
    void verify_accessToken_isRejected() {
        String accessToken = new AccessTokenProvider(JwtTestSupport.codec(), properties)
                .create(1L, MemberRole.WORKER);

        assertThatThrownBy(() -> provider.verify(accessToken))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("만료된 refresh token을 검증하면 예외가 발생한다")
    void verify_expired_throwsException() {
        var expiredProvider = new RefreshTokenProvider(
                JwtTestSupport.codecFrozenInPast(JwtTestSupport.REFRESH_TTL.plus(Duration.ofMinutes(1))),
                properties);
        RefreshTokenInfo expiredRefreshToken = expiredProvider.issue(1L);

        assertThatThrownBy(() -> provider.verify(expiredRefreshToken.token()))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("다른 비밀키로 서명된(변조된) refresh token을 검증하면 예외가 발생한다")
    void verify_invalidSignature_throwsException() {
        var otherKeyProvider = new RefreshTokenProvider(
                JwtTestSupport.codec(JwtTestSupport.OTHER_SECRET),
                JwtTestSupport.properties(JwtTestSupport.OTHER_SECRET));
        RefreshTokenInfo tokenSignedWithOtherKey = otherKeyProvider.issue(1L);

        assertThatThrownBy(() -> provider.verify(tokenSignedWithOtherKey.token()))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("형식이 잘못된 문자열을 refresh token으로 검증하면 예외가 발생한다")
    void verify_malformedToken_throwsException() {
        assertThatThrownBy(() -> provider.verify("this-is-not-a-jwt"))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("subject가 숫자가 아닌 refresh token을 검증하면 예외가 발생한다")
    void verify_nonNumericSubject_throwsException() {
        String tokenWithNonNumericSubject = JwtTestSupport.codec()
                .sign("not-a-member-id", JwtTestSupport.REFRESH_TTL, TokenType.REFRESH, Map.of())
                .token();

        assertThatThrownBy(() -> provider.verify(tokenWithNonNumericSubject))
                .isInstanceOf(InvalidTokenException.class);
    }
}
