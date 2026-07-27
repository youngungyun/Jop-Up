package com.ssafy.jobup.domain.member.entity;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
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

    @Column(nullable = false, unique = true, length = 100)
    private String phone;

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

    @Builder
    private Member(MemberRole role, String phone, String name, MemberStatus status) {
        this.role = role;
        this.phone = phone;
        this.name = name;
        this.status = status;
    }

    public void assignOAuthAccount(OAuthAccount oAuthAccount) {
        this.oAuthAccount = oAuthAccount;
    }
}
