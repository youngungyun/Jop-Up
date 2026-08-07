package com.ssafy.jobup.domain.jobpost.dto;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

/** 관심 지역 Feed와 일반 검색에서 함께 사용하는 공고 검색 조건입니다. */
public record JobPostSearchCondition(
        List<String> sigunguCodes,
        String keyword,
        List<Long> workConditionIds,
        List<Long> certificationIds,
        LocalDateTime workStartFrom,
        LocalDateTime workStartTo,
        LocalTime workStartTimeFrom,
        LocalTime workStartTimeTo
) {
    public JobPostSearchCondition {
        sigunguCodes = distinct(sigunguCodes);
        workConditionIds = distinct(workConditionIds);
        certificationIds = distinct(certificationIds);
    }

    private static <T> List<T> distinct(List<T> values) {
        return values == null ? List.of() : values.stream().filter(java.util.Objects::nonNull).distinct().toList();
    }
}
