package com.ssafy.jobup.domain.profile.workpreference.dto.response;

import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근무 조건 응답 DTO")
public record WorkConditionResponse(
        @Schema(description = "근무 조건 ID")
        Long workConditionId,
        @Schema(description = "근무 조건 코드")
        String code,
        @Schema(description = "근무 조건 세부 내용")
        String details
) {

    public static WorkConditionResponse fromEntity(WorkCondition workCondition) {
        return new WorkConditionResponse(
                workCondition.getId(),
                workCondition.getCode(),
                workCondition.getDetails()
        );
    }
}
