package com.ssafy.jobup.domain.application.dto;

import java.time.LocalDateTime;

/** 확정된 근무 일정 한 건 (일정 탭·달력). 끝난 근무는 정산 도메인이 담당하므로 안 내려간다. */
public record ScheduleItemResponse(
        Long applicationId,
        Long jobPostId,
        String jobTitle,
        LocalDateTime startAt,
        LocalDateTime endAt,
        Integer pay,
        String status
) {
}
