package com.ssafy.jobup.domain.auth.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import jakarta.annotation.Nullable;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "member_refresh_token")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MemberRefreshToken {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id")
    private  Member member;

    @Column(name = "token_hash", nullable = false,
    comment = "해싱된 리프레시 토큰")
    private String tokenHash;

    @Column(name = "issued_at", nullable = false, updatable = false)
    private Instant issuedAt;

    @Column(name = "expires_at", nullable = false, updatable = false)
    private Instant expiresAt;

    @Column(name = "revoked_at")
    private @Nullable Instant revokedAt;

    @Builder
    private MemberRefreshToken(Member member, String tokenHash,
                               Instant issuedAt,
                               Instant expiresAt) {
        this.member = member;
        this.tokenHash = tokenHash;
        this.issuedAt = issuedAt;
        this.expiresAt = expiresAt;
    }

    /**
     * 이 토큰이 재발급에 쓸 수 있는 상태인지 확인한다. 쓸 수 없으면 예외를 던진다.
     * <p>
     * 만료된 경우에는 다시 쓰이지 않도록 폐기까지 함께 처리한다.
     * 호출자가 상태를 꺼내 판단하지 않도록 엔티티가 직접 불변식을 지킨다.
     *
     * @throws UnusableRefreshTokenException 이미 폐기되었거나 만료된 토큰
     */
    public void ensureUsable(Instant now) {
        if (isRevoked()) {
            throw new UnusableRefreshTokenException("already revoked");
        }
        if (expiresAt.isBefore(now)) {
            revoke(now);
            throw new UnusableRefreshTokenException("expired");
        }
    }

    public boolean isExpired() {
        return isExpired(Instant.now());
    }

    public boolean isExpired(Instant now) {
        return expiresAt.isBefore(now);
    }

    public boolean isRevoked() {
        return revokedAt != null;
    }

    public void revoke() {
        revoke(Instant.now());
    }

    public void revoke(Instant now) {
        this.revokedAt = now;
    }
}
