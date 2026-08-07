package com.ssafy.jobup.domain.survey.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "구인자 설문 결과 요청 DTO")
public record EmployerSurveySummaryResponse(
        @Schema(description = "총 설문 개수")
        Long reviewCount,
        @Schema(description = "공고와 맞는 작업 긍정 설문 개수")
        Long jobMatchedPostingCount,
        @Schema(description = "제 시간에 작업 종료 긍정 설문 개수")
        Long finishedOnTimeCount,
        @Schema(description = "친철했는지 긍정 설문 개수")
        Long wasFriendlyCount
) {
}
