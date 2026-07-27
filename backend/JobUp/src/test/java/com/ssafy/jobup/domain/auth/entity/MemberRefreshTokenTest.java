package com.ssafy.jobup.domain.auth.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;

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

    private MemberRefreshToken createRefreshToken(Instant issuedAt, Instant expiresAt) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .phone("010-1234-5678")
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
