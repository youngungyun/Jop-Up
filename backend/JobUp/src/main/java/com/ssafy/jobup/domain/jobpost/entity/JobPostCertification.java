package com.ssafy.jobup.domain.jobpost.entity;

import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "job_post_certification")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class JobPostCertification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false)
    private JobPost jobPost;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "certification_id", nullable = false)
    private Certification certification;

    @Enumerated(EnumType.STRING)
    private CertificationRequirementType requirementType;

    private JobPostCertification(
            JobPost jobPost,
            Certification certification,
            CertificationRequirementType requirementType
    ) {
        this.jobPost = jobPost;
        this.certification = certification;
        this.requirementType = requirementType;
    }

    static JobPostCertification create(
            JobPost jobPost,
            Certification certification,
            CertificationRequirementType requirementType
    ) {
        return new JobPostCertification(jobPost, certification, requirementType);
    }
}
