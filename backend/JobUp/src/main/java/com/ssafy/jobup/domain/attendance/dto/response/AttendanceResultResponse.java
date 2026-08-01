package com.ssafy.jobup.domain.attendance.dto.response;

import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import io.swagger.v3.oas.annotations.media.Schema;

import java.time.Instant;

@Schema(description = "출/퇴근 처리 후 결과 응답 DTO")
public record AttendanceResultResponse(
        @Schema(description = "출/퇴근 구분")
        CodeType type,

        @Schema(description = "처리 후 현재 상태")
        AttendanceStatus status,

        @Schema(description = "처리된 시간")
        Instant processedAt
) {
}
