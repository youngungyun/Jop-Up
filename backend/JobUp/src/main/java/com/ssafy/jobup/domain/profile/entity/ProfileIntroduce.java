package com.ssafy.jobup.domain.profile.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "profile_introduce")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class ProfileIntroduce extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(columnDefinition = "TEXT")
    private String introduce;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id", unique = true, nullable = false)
    private Member member;

    @Builder
    private ProfileIntroduce(String introduce, Member member) {
        this.introduce = introduce;
        this.member = member;
    }

    public void updateIntroduce(String introduce) {
        this.introduce = introduce;
    }
}
