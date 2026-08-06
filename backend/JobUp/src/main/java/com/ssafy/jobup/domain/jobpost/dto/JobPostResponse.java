package com.ssafy.jobup.domain.jobpost.dto;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import com.ssafy.jobup.domain.jobpost.entity.CertificationRequirementType;
import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationCatalogResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 공고 응답 (F09/F11). 엔티티를 그대로 노출하지 않고 필요한 필드만 담는다.
 * remainingCount(잔여 인원)는 저장 값이 아니라 계산 값이다.
 */
public record JobPostResponse(
        Long id,
        Long employerId,
        String title,
        String description,
        LocalDateTime workStartAt,
        LocalDateTime workEndAt,
        Integer pay,
        String addressBase,
        String addressDetail,
        String sido,
        String sigungu,
        String sigunguCode,
        Integer recruitCount,
        Integer filledCount,
        Integer remainingCount,
        LocalDateTime applicationDeadline,
        JobPostStatus status,
        LocalDateTime createdAt,
        // 신청 최소 신뢰 점수(0-100). null이면 제한 없음. 구직자 앱이 신청 자격 판정에 쓴다.
        Integer minTrustScore,
        List<WorkConditionResponse> workConditions,
        List<CertificationCatalogResponse> requiredCertifications,
        List<CertificationCatalogResponse> preferredCertifications
) {
    public static JobPostResponse from(JobPost p) {
        return new JobPostResponse(
                p.getId(),
                p.getEmployerId(),
                p.getTitle(),
                p.getDescription(),
                p.getWorkStartAt(),
                p.getWorkEndAt(),
                p.getPay(),
                p.getAddressBase(),
                p.getAddressDetail(),
                p.getSido(),
                p.getSigungu(),
                p.getSigunguCode(),
                p.getRecruitCount(),
                p.getFilledCount(),
                p.getRecruitCount() - p.getFilledCount(), // 잔여 = 정원 - 확정
                p.getApplicationDeadline(),
                p.getStatus(),
                p.getCreatedAt(),
                p.getMinTrustScore(),
                p.getJobPostWorkConditions().stream()
                        .map(item -> WorkConditionResponse.fromEntity(item.getWorkCondition()))
                        .toList(),
                p.getJobPostCertifications().stream()
                        .filter(item -> item.getRequirementType() == CertificationRequirementType.REQUIRED)
                        .map(item -> CertificationCatalogResponse.fromEntity(item.getCertification()))
                        .toList(),
                p.getJobPostCertifications().stream()
                        .filter(item -> item.getRequirementType() == CertificationRequirementType.PREFERRED)
                        .map(item -> CertificationCatalogResponse.fromEntity(item.getCertification()))
                        .toList()
        );
    }
}
