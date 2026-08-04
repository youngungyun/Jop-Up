package com.ssafy.jobup.domain.ai.dto;

import java.util.List;
import java.time.LocalDateTime;
import java.time.LocalTime;

/** 대화 중 누적되는 공고 검색 조건이다. */
public record AgentSearchDraft(
        String districtName,
        String sigunguCode,
        List<String> jobKeywords,
        String workTime,
        LocalDateTime workStartFrom,
        LocalDateTime workStartTo,
        LocalTime workStartTimeFrom,
        LocalTime workStartTimeTo,
        List<String> preferredConditions,
        List<Long> workConditionIds,
        List<Long> certificationIds,
        List<String> unrestrictedFields
) {
}
