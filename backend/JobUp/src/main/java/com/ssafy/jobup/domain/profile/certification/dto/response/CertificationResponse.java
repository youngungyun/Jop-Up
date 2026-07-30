package com.ssafy.jobup.domain.profile.certification.dto.response;

import com.ssafy.jobup.domain.profile.certification.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.certification.entity.VerifyStatus;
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

    /**
     * 중간 엔티티를 펼쳐 응답을 만든다.
     * certification 연관을 여기서 타므로 반드시 트랜잭션 경계 안에서 호출해야 한다
     * (LAZY 연관이고, 조회 쿼리는 @EntityGraph 로 함께 가져온다).
     */
    public static CertificationResponse fromEntity(ProfileCertification profileCertification) {
        return new CertificationResponse(
                profileCertification.getCertification().getId(),
                profileCertification.getCertification().getName(),
                profileCertification.getVerifyStatus()
        );
    }
}
