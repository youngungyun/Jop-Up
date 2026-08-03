package com.ssafy.jobup.domain.member.entity;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.trust.entity.TrustScore;
import com.ssafy.jobup.domain.wallet.entity.Wallet;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "member")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class Member extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, updatable = false, length = 10)
    private MemberRole role;

    @Column(nullable = false, length = 100)
    private String name;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private MemberStatus status;

    @OneToOne(mappedBy = "member", fetch = FetchType.LAZY,
    cascade = CascadeType.PERSIST)
    private OAuthAccount oAuthAccount;

    @OneToMany(mappedBy = "member", fetch = FetchType.LAZY,
    cascade = CascadeType.PERSIST)
    private List<MemberRefreshToken> refreshTokens = new ArrayList<>();

    @OneToOne(mappedBy = "member", fetch = FetchType.LAZY, cascade = CascadeType.PERSIST)
    private Wallet wallet;

    @OneToOne(mappedBy = "worker", fetch = FetchType.LAZY, cascade = CascadeType.PERSIST)
    private TrustScore trustScore;

    @Builder
    private Member(MemberRole role, String name, MemberStatus status) {
        this.role = role;
        this.name = name;
        this.status = status;
    }

    public void assignOAuthAccount(OAuthAccount oAuthAccount) {
        this.oAuthAccount = oAuthAccount;
    }

    public void assignWallet(Wallet wallet) {
        this.wallet = wallet;
    }

    public void assignTrustScore(TrustScore trustScore) {
        this.trustScore = trustScore;
    }

    public void changeName(String name) {
        this.name = name;
    }
}
