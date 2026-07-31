package com.ssafy.jobup.domain.profile.workpreference.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

import java.util.List;

@Schema(description = "선호 근무 조건 수정 요청 DTO")
public record ModifyPreferWorkConditionRequest(
        @Schema(description = "선택한 근무 조건 ID 목록")
        List<Long> workConditionIds
) {
}
