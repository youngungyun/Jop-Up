package com.ssafy.jobup.domain.ai.dto;

import java.util.List;

/** Spring이 인증된 사용자 프로필에서 조립해 FastAPI로 보내는 에이전트 컨텍스트다. */
public record AgentContextRequest(
        List<AgentDistrict> interestDistricts,
        List<String> experienceKeywords,
        List<String> certificationNames,
        List<Long> verifiedCertificationIds,
        List<String> preferredWorkTimes,
        List<String> preferredWorkConditions,
        List<Long> preferredWorkConditionIds
) {
}
