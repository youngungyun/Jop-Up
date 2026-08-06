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
        String status,
        // 근무별 출근/퇴근 상태(NOT_STARTED/IN_PROGRESS/COMPLETED/NO_SHOW). 기록이 없으면 null.
        // 프론트가 출근 인증 버튼 상태(연두·비활성)를 정하는 데 쓴다.
        String attendanceStatus
) {
}
