package com.ssafy.jobup.domain.profile.introduction.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "자기소개 변경 요청 DTO")
public record ModifyIntroductionRequest(
        @Schema(description = "변경할 자기소개")
        String introduction
) {
}
