package com.ssafy.jobup.domain.attendance.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "출/퇴근 요청 DTO")
public record AttendanceRequest(
        @Schema(description = "출퇴근 코드")
        String code
) {
}
