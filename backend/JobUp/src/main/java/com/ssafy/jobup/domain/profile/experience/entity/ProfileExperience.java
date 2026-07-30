package com.ssafy.jobup.domain.profile.experience.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;

@Entity
@Table(name = "profile_experience")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class ProfileExperience extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(length = 100, nullable = false)
    private String details;

    @Column(name = "work_month", nullable = false, comment = "업무 월수")
    private Integer workMonth;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @Builder
    private ProfileExperience(String details, Integer workMonth, Member member) {
        this.details = details;
        this.workMonth = workMonth;
        this.member = member;
    }
}
