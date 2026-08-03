package com.ssafy.jobup.domain.ai.dto;

/** Spring이 FastAPI에 전달하는 에이전트 대화 요청이다. */
public record FastApiAgentMessageRequest(
        AgentContextRequest context,
        String message,
        AgentSearchDraft searchDraft,
        String lastQuestion
) {
}
