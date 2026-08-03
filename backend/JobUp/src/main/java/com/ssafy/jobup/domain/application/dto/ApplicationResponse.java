package com.ssafy.jobup.domain.application.dto;

import com.ssafy.jobup.domain.application.entity.Application;

import java.time.LocalDateTime;

/** 신청 결과. waitingNumber는 WAITING일 때만 값이 있고 CONFIRMED면 null. */
public record ApplicationResponse(
        Long id,
        Long jobPostId,
        String status,
        LocalDateTime appliedAt,
        Integer waitingNumber
) {

    public static ApplicationResponse from(Application application, Integer waitingNumber) {
        return new ApplicationResponse(
                application.getId(),
                application.getJobPostId(),
                application.getStatus().name(),
                application.getAppliedAt(),
                waitingNumber
        );
    }
}
