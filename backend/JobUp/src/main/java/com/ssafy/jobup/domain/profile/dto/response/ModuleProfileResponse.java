package com.ssafy.jobup.domain.profile.dto.response;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.introduction.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import io.swagger.v3.oas.annotations.media.Schema;

import java.util.List;

@Schema(description = "멤버의 프로필 통합 조회 응답 DTO")
public record ModuleProfileResponse(
        @Schema(description = "자기소개, 테이블에 없으면 빈 문자열임")
        IntroductionResponse introduction,

        @Schema(description = "멤버가 가진 자격증 리스트")
        List<CertificationResponse> certificationList,

        @Schema(description = "멤버의 경력 리스트")
        List<ExperienceResponse> experienceList,

        @Schema(description = "멤버가 선호하는 근무 시간 목록")
        List<WorkTimeResponse> preferWorkTimeList,

        @Schema(description = "멤버가 선호하는 근무 조건 목록")
        List<WorkConditionResponse> preferWorkConditionList
) {
}
