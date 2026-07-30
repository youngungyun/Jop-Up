package com.ssafy.jobup.domain.profile.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "경력 응답 DTO")
public record ExperienceResponse(

        @Schema(description = "경력 ID")
        Long experienceId,
        @Schema(description = "경력 세부 사항")
        String details,
        @Schema(description = "근무 개월")
        Integer workMonth
) {
}
