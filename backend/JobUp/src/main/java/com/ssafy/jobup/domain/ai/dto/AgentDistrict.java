package com.ssafy.jobup.domain.ai.dto;

/** AI 에이전트가 지역명과 시군구 코드를 함께 다루기 위한 값이다. */
public record AgentDistrict(
        String districtName,
        String sigunguCode
) {
}
