package com.ssafy.jobup.domain.auth.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import java.time.Instant;

@Entity
@Table(name = "oauth_account",
uniqueConstraints = @UniqueConstraint(columnNames = {"provider", "provider_user_id"}))
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class OAuthAccount {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id", unique = true)
    private Member member;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, updatable = false, length = 15)
    private OAuthProvider provider;

    @Column(name = "provider_user_id", nullable = false, updatable = false)
    private String providerUserId;

    @Column(nullable = false, length = 100)
    private String email;

    @CreationTimestamp
    @Column(name = "connected_at", nullable = false)
    private Instant connectedAt;

    @Builder
    private OAuthAccount(Member member, OAuthProvider provider, String providerUserId, String email) {
        this.member = member;
        this.provider = provider;
        this.providerUserId = providerUserId;
        this.email = email;

        member.assignOAuthAccount(this);
    }
}
