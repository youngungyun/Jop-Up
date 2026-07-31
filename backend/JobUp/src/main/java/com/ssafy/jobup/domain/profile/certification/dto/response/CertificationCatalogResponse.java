package com.ssafy.jobup.domain.profile.certification.dto.response;

import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "자격증 목록 응답 DTO")
public record CertificationCatalogResponse(
        @Schema(description = "자격증 ID")
        Long id,

        @Schema(description = "자격증 이름")
        String name
) {

    public static CertificationCatalogResponse fromEntity(Certification certification) {
        return new CertificationCatalogResponse(
                certification.getId(),
                certification.getName()
        );
    }
}
