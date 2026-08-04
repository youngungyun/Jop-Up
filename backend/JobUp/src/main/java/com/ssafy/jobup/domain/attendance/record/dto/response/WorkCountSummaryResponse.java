package com.ssafy.jobup.domain.attendance.record.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근무 횟수 요약 응답 DTO")
public record WorkCountSummaryResponse(
        @Schema(description = "총 근무 횟수(노쇼 포함)")
        Integer workCount,
        @Schema(description = "정상 완료한 근무 횟수")
        Integer completedWorkCount
) {
}
