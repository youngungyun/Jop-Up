package com.ssafy.jobup.domain.ai.dto;

import java.util.List;

/** 대화 중 누적되는 공고 검색 조건이다. */
public record AgentSearchDraft(
        String districtName,
        String sigunguCode,
        List<String> jobKeywords,
        String workTime,
        Integer workStartWithinDays,
        List<String> preferredConditions,
        List<String> unrestrictedFields
) {
}
