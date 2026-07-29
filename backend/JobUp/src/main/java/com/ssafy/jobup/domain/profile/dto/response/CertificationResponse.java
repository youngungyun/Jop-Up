package com.ssafy.jobup.domain.profile.dto.response;

import com.ssafy.jobup.domain.profile.entity.VerifyStatus;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "자격증 조회 응답 DTO")
public record CertificationResponse(
        @Schema(description = "자격증 ID")
        Long certificationId,
        @Schema(description = "자격증 이름")
        String name,
        @Schema(description = "인증 상태")
        VerifyStatus verifyStatus
) {
}
