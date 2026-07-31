package com.ssafy.jobup.domain.profile.introduction.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "자기소개 조회 응답 DTO")
public record IntroductionResponse(
        @Schema(description = "자기소개. 최초 입력 전에는 빈 문자열")
        String introduction
) {
}
