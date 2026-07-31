package com.ssafy.jobup.domain.auth.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatNoException;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class MemberRefreshTokenTest {

    @Test
    @DisplayName("expiresAt이 현재보다 미래면 만료되지 않은 것으로 판단한다")
    void isExpired_notYetExpired_returnsFalse() {
        MemberRefreshToken refreshToken = createRefreshToken(
                Instant.now().minusSeconds(60),
                Instant.now().plusSeconds(60)
        );

        assertThat(refreshToken.isExpired()).isFalse();
    }

    @Test
    @DisplayName("expiresAt이 현재보다 과거면 만료된 것으로 판단한다")
    void isExpired_alreadyExpired_returnsTrue() {
        MemberRefreshToken refreshToken = createRefreshToken(
                Instant.now().minusSeconds(120),
                Instant.now().minusSeconds(60)
        );

        assertThat(refreshToken.isExpired()).isTrue();
    }

    @Test
    @DisplayName("revoke() 호출 전에는 revoked 상태가 아니다")
    void isRevoked_beforeRevoke_returnsFalse() {
        MemberRefreshToken refreshToken = createRefreshToken(
                Instant.now(), Instant.now().plusSeconds(60));

        assertThat(refreshToken.isRevoked()).isFalse();
    }

    @Test
    @DisplayName("revoke()를 호출하면 revoked 상태가 되고 revokedAt이 채워진다")
    void revoke_setsRevokedAt() {
        MemberRefreshToken refreshToken = createRefreshToken(
                Instant.now(), Instant.now().plusSeconds(60));

        refreshToken.revoke();

        assertThat(refreshToken.isRevoked()).isTrue();
        assertThat(refreshToken.getRevokedAt()).isNotNull();
    }

    // ----- ensureUsable() -----

    @Test
    @DisplayName("ensureUsable - 폐기되지 않고 만료 전이면 통과한다")
    void ensureUsable_usableToken_doesNotThrow() {
        Instant now = Instant.parse("2026-07-30T00:00:00Z");
        MemberRefreshToken refreshToken = createRefreshToken(now, now.plusSeconds(3600));

        assertThatNoException().isThrownBy(() -> refreshToken.ensureUsable(now));
    }

    @Test
    @DisplayName("ensureUsable - 만료된 토큰이면 스스로 폐기하고 예외를 던진다")
    void ensureUsable_expiredToken_revokesItselfAndThrows() {
        Instant now = Instant.parse("2026-07-30T00:00:00Z");
        MemberRefreshToken refreshToken = createRefreshToken(
                now.minusSeconds(120), now.minusSeconds(60));

        assertThatThrownBy(() -> refreshToken.ensureUsable(now))
                .isInstanceOf(UnusableRefreshTokenException.class);

        assertThat(refreshToken.isRevoked()).isTrue();
        assertThat(refreshToken.getRevokedAt()).isEqualTo(now);
    }

    @Test
    @DisplayName("ensureUsable - 이미 폐기된 토큰이면 예외를 던진다")
    void ensureUsable_revokedToken_throws() {
        Instant now = Instant.parse("2026-07-30T00:00:00Z");
        MemberRefreshToken refreshToken = createRefreshToken(now, now.plusSeconds(3600));
        Instant revokedAt = now.minusSeconds(10);
        refreshToken.revoke(revokedAt);

        assertThatThrownBy(() -> refreshToken.ensureUsable(now))
                .isInstanceOf(UnusableRefreshTokenException.class);
    }

    @Test
    @DisplayName("ensureUsable - 만료됐고 이미 폐기된 토큰은 폐기 시각을 덮어쓰지 않는다")
    void ensureUsable_expiredAndRevoked_keepsOriginalRevokedAt() {
        Instant now = Instant.parse("2026-07-30T00:00:00Z");
        MemberRefreshToken refreshToken = createRefreshToken(
                now.minusSeconds(120), now.minusSeconds(60));
        Instant originalRevokedAt = now.minusSeconds(30);
        refreshToken.revoke(originalRevokedAt);

        assertThatThrownBy(() -> refreshToken.ensureUsable(now))
                .isInstanceOf(UnusableRefreshTokenException.class);

        // revoked 를 먼저 검사하므로 기존 폐기 시각이 보존된다.
        assertThat(refreshToken.getRevokedAt()).isEqualTo(originalRevokedAt);
    }

    private MemberRefreshToken createRefreshToken(Instant issuedAt, Instant expiresAt) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();

        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash("hashed-token")
                .issuedAt(issuedAt)
                .expiresAt(expiresAt)
                .build();
    }
}
