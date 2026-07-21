package com.ssafy.jobup.domain.jobpost.dto;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;

import java.time.LocalDateTime;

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
        LocalDateTime createdAt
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
                p.getCreatedAt()
        );
    }
}
