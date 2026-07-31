package com.ssafy.jobup.domain.profile.certification.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;

@Entity
@Table(name = "profile_certification", comment = "멤버-자격증 중간 테이블")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class ProfileCertification extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    @Column(name = "verify_status", nullable = false)
    private VerifyStatus verifyStatus;

    @ManyToOne
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "certification_id", nullable = false)
    private Certification certification;

    @Builder
    private ProfileCertification(Member member, Certification certification) {
        this.verifyStatus = VerifyStatus.PENDING;
        this.member = member;
        this.certification = certification;
    }

    public void updateVerifyStatus(VerifyStatus verifyStatus) {
        this.verifyStatus = verifyStatus;
    }
}
