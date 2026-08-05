package com.ssafy.jobup.domain.mypage.dto.response;

import com.ssafy.jobup.domain.attendance.record.dto.response.WorkCountSummaryResponse;
import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictResponse;
import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Builder;

import java.util.List;

@Schema(description = "내 정보 페이지 통합 응답 DTO")
@Builder
public record MyPageResponse(
        @Schema(description = "멤버 이름")
        String name,
        @Schema(description = "이메일")
        String email,
        @Schema(description = "근무 횟수 요약")
        WorkCountSummaryResponse workCountSummary,
        @Schema(description = "신뢰 점수")
        Integer trustScore,
        @Schema(description = "잔액")
        Long balance,
        @Schema(description = "관심 지역 목록")
        List<InterestDistrictResponse> interestDistrictList,
        @Schema(description = "등록 자격증 목록")
        List<CertificationResponse> certificationsList,
        @Schema(description = "등록 경력 목록")
        List<ExperienceResponse> experienceResponsesList,
        @Schema(description = "선호 근무 시간 목록")
        List<WorkTimeResponse> preferWorkTimeList,
        @Schema(description = "선호 근무 조건 목록")
        List<WorkConditionResponse> preferWorkConditionList,
        @Schema(description = "자기소개")
        String introduction
) {
}
