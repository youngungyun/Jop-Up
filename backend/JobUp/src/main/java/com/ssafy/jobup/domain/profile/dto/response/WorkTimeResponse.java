package com.ssafy.jobup.domain.profile.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근무 시간 응답 DTO")
public record WorkTimeResponse(
        @Schema(description = "근무 시간 ID")
        Long workTimeId,
        @Schema(description = "근무 시간 코드")
        String code,
        @Schema(description = "근무 시간 세부 내용")
        String details
) {}
