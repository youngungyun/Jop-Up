package com.ssafy.jobup.domain.profile.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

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

    @Column(name = "work_year", nullable = false, comment = "업무 연차")
    private Integer workYear;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @Builder
    private ProfileExperience(String details, Integer workYear, Member member) {
        this.details = details;
        this.workYear = workYear;
        this.member = member;
    }
}
