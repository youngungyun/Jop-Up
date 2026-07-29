package com.ssafy.jobup.domain.profile.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "자격증 조회 응답 DTO")
public record CertificationResponse(
        @Schema(description = "자격증 ID")
        Long id,
        @Schema(description = "자격증 이름")
        String name
) {
}
