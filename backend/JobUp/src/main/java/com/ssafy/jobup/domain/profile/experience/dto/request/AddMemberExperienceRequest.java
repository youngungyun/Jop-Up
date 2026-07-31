package com.ssafy.jobup.domain.profile.experience.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "경력 사항 추가 요청 DTO")
public record AddMemberExperienceRequest(
        @Schema(description = "경력 세부 사항")
        String details,

        @Schema(description = "근무 개월")
        Integer workMonth
) {
}
