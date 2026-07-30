package com.ssafy.jobup.domain.profile.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근무 조건 응답 DTO")
public record WorkConditionResponse(
        @Schema(description = "근무 조건 ID")
        Long workConditionId,
        @Schema(description = "근무 조건 코드")
        String code,
        @Schema(description = "근무 조건 세부 내용")
        String details
) {}
