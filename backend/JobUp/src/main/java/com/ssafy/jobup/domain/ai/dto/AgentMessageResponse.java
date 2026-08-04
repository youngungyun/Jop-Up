package com.ssafy.jobup.domain.ai.dto;

import java.util.List;

/** FastAPI가 정리한 대화 응답을 프론트에 그대로 전달하는 DTO다. */
public record AgentMessageResponse(
        String reply,
        AgentSearchDraft searchDraft,
        List<String> missingFields,
        String nextQuestion,
        List<String> exampleAnswers,
        boolean readyToSearch,
        String nextAction
) {
}
