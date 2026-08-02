package com.ssafy.jobup.domain.trust.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근로자의 신뢰 점수 요청 DTO")
public record TrustScoreResponse(
        @Schema(description = "신뢰 점수")
        Integer trustScore
        ) {
}
