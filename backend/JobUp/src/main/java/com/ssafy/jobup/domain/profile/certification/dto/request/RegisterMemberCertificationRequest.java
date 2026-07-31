package com.ssafy.jobup.domain.profile.certification.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "소유한 자격증 등록 요청 DTO")
public record RegisterMemberCertificationRequest(
        @Schema(description = "등록할 자격증의 ID")
        Long certificationId
) {
}
