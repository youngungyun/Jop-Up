package com.ssafy.jobup.domain.profile.introduction.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;

@Entity
@Table(name = "profile_introduction")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class ProfileIntroduction extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(columnDefinition = "TEXT")
    private String introduction;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id", unique = true, nullable = false)
    private Member member;

    @Builder
    private ProfileIntroduction(String introduction, Member member) {
        this.introduction = introduction;
        this.member = member;
    }

    public void updateIntroduction(String introduction) {
        this.introduction = introduction;
    }
}
