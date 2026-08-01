package com.ssafy.jobup.domain.attendance.code.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "출/퇴근 코드 응답 DTO")
public record AttendanceCodeResponse(
        @Schema(description = "코드")
        String code
) {
}
