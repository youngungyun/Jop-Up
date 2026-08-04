package com.ssafy.jobup.domain.ai.exception;

/** FastAPI 에이전트 서비스와 통신하거나 응답을 해석하지 못했을 때 발생한다. */
public class AiAgentServiceFailedException extends RuntimeException {

    public AiAgentServiceFailedException() {
        super("AI 에이전트 서비스를 호출할 수 없습니다.");
    }
}
