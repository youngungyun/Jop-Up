package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.UnusableRefreshTokenException;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenHasher;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenInfo;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.repository.MemberRefreshTokenRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class RefreshTokenStoreTest {

    private static final String RAW_TOKEN = "raw-refresh-token";
    private static final String HASHED_TOKEN = "hashed-refresh-token";
    private static final Long MEMBER_ID = 1L;
    private static final Instant NOW = Instant.parse("2026-07-30T00:00:00Z");

    @Mock
    private MemberRefreshTokenRepository repository;

    @Mock
    private RefreshTokenHasher hasher;

    @Mock
    private RefreshTokenProvider refreshTokenProvider;

    private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);

    private RefreshTokenStore store() {
        return new RefreshTokenStore(repository, hasher, refreshTokenProvider, clock);
    }

    @Test
    @DisplayName("issue - 원문이 아닌 해시를 저장하고 원문 토큰을 반환한다")
    void issue_persistsHashAndReturnsRawToken() {
        Member member = AuthFixtures.member(MEMBER_ID, MemberRole.WORKER);
        Instant issuedAt = NOW;
        Instant expiresAt = NOW.plusSeconds(3600);

        given(refreshTokenProvider.issue(MEMBER_ID))
                .willReturn(new RefreshTokenInfo(RAW_TOKEN, issuedAt, expiresAt));
        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);

        String returned = store().issue(member);

        assertThat(returned).isEqualTo(RAW_TOKEN);

        ArgumentCaptor<MemberRefreshToken> saved = ArgumentCaptor.forClass(MemberRefreshToken.class);
        verify(repository).save(saved.capture());
        assertThat(saved.getValue().getTokenHash()).isEqualTo(HASHED_TOKEN);
        assertThat(saved.getValue().getTokenHash()).isNotEqualTo(RAW_TOKEN);
        assertThat(saved.getValue().getIssuedAt()).isEqualTo(issuedAt);
        assertThat(saved.getValue().getExpiresAt()).isEqualTo(expiresAt);
    }

    @Test
    @DisplayName("loadUsable - 사용 가능한 토큰이면 그대로 돌려준다")
    void loadUsable_usableToken_returnsIt() {
        MemberRefreshToken stored = usableToken();
        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByMemberIdAndTokenHash(MEMBER_ID, HASHED_TOKEN))
                .willReturn(Optional.of(stored));

        assertThat(store().loadUsable(MEMBER_ID, RAW_TOKEN)).isSameAs(stored);
    }

    @Test
    @DisplayName("loadUsable - 저장된 토큰이 없으면 InvalidTokenException 발생")
    void loadUsable_notFound_throwsException() {
        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByMemberIdAndTokenHash(MEMBER_ID, HASHED_TOKEN))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> store().loadUsable(MEMBER_ID, RAW_TOKEN))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("loadUsable - 만료된 토큰이면 폐기 처리 후 예외 발생")
    void loadUsable_expiredToken_revokesAndThrows() {
        MemberRefreshToken expired = AuthFixtures.refreshToken(
                AuthFixtures.member(MEMBER_ID, MemberRole.WORKER),
                HASHED_TOKEN, NOW.minusSeconds(120), NOW.minusSeconds(60));

        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByMemberIdAndTokenHash(MEMBER_ID, HASHED_TOKEN))
                .willReturn(Optional.of(expired));

        assertThatThrownBy(() -> store().loadUsable(MEMBER_ID, RAW_TOKEN))
                .isInstanceOf(UnusableRefreshTokenException.class);

        assertThat(expired.isRevoked()).isTrue();
    }

    @Test
    @DisplayName("loadUsable - 이미 폐기된 토큰이면 예외 발생")
    void loadUsable_revokedToken_throwsException() {
        MemberRefreshToken revoked = usableToken();
        revoked.revoke(NOW.minusSeconds(10));

        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByMemberIdAndTokenHash(MEMBER_ID, HASHED_TOKEN))
                .willReturn(Optional.of(revoked));

        assertThatThrownBy(() -> store().loadUsable(MEMBER_ID, RAW_TOKEN))
                .isInstanceOf(UnusableRefreshTokenException.class);
    }

    @Test
    @DisplayName("revoke - 저장된 토큰을 폐기한다")
    void revoke_marksTokenRevoked() {
        MemberRefreshToken stored = usableToken();
        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByTokenHash(HASHED_TOKEN)).willReturn(Optional.of(stored));

        store().revoke(RAW_TOKEN);

        assertThat(stored.isRevoked()).isTrue();
    }

    @Test
    @DisplayName("revoke - 이미 폐기된 토큰이어도 예외 없이 다시 폐기 처리한다")
    void revoke_alreadyRevoked_doesNotThrow() {
        MemberRefreshToken revoked = usableToken();
        revoked.revoke(NOW.minusSeconds(10));

        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByTokenHash(HASHED_TOKEN)).willReturn(Optional.of(revoked));

        store().revoke(RAW_TOKEN);

        assertThat(revoked.isRevoked()).isTrue();
    }

    @Test
    @DisplayName("revoke - 저장된 토큰이 없으면 InvalidTokenException 발생")
    void revoke_notFound_throwsException() {
        given(hasher.hash(RAW_TOKEN)).willReturn(HASHED_TOKEN);
        given(repository.findByTokenHash(HASHED_TOKEN)).willReturn(Optional.empty());

        assertThatThrownBy(() -> store().revoke(RAW_TOKEN))
                .isInstanceOf(InvalidTokenException.class);
    }

    private MemberRefreshToken usableToken() {
        return AuthFixtures.refreshToken(
                AuthFixtures.member(MEMBER_ID, MemberRole.WORKER),
                HASHED_TOKEN, NOW, NOW.plusSeconds(3600));
    }
}
