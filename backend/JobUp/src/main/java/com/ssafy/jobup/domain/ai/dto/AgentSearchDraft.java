package com.ssafy.jobup.domain.ai.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import java.time.LocalDateTime;
import java.time.LocalTime;

/** 대화 중 누적되는 공고 검색 조건이다. */
@Schema(description = "AI가 누적한 공고 검색 조건입니다. 프론트는 다음 대화 요청에 이 객체 전체를 그대로 전달합니다.")
public record AgentSearchDraft(
        @Schema(description = "선택한 관심 지역명", example = "광주광역시 북구") String districtName,
        @Schema(description = "선택한 지역의 시군구 코드", example = "29170") String sigunguCode,
        @Schema(description = "검색할 업무 키워드", example = "[\"카페\", \"서빙\"]") List<String> jobKeywords,
        @Schema(description = "사용자가 말한 근무 시간 설명", example = "오전") String workTime,
        @Schema(description = "근무 가능 기간 시작 시각", example = "2026-08-04T00:00:00") LocalDateTime workStartFrom,
        @Schema(description = "근무 가능 기간 종료 제외 시각", example = "2026-08-07T00:00:00") LocalDateTime workStartTo,
        @Schema(description = "근무 가능 시간대 시작", example = "06:00:00") LocalTime workStartTimeFrom,
        @Schema(description = "근무 가능 시간대 종료", example = "12:00:00") LocalTime workStartTimeTo,
        @Schema(description = "사용자가 말한 선호 근무 조건") List<String> preferredConditions,
        @Schema(description = "선택한 근무 조건 ID") List<Long> workConditionIds,
        @Schema(description = "선택한 자격증 ID") List<Long> certificationIds,
        @Schema(description = "무관으로 선택해 재질문하지 않을 필드명", example = "[\"certifications\"]") List<String> unrestrictedFields
) {
}
