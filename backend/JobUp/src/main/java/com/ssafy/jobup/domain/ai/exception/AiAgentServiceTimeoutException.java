package com.ssafy.jobup.domain.ai.exception;

/** FastAPI 에이전트가 설정된 시간 안에 응답하지 못했을 때 발생한다. */
public class AiAgentServiceTimeoutException extends RuntimeException {

    public AiAgentServiceTimeoutException() {
        super("AI 에이전트 응답 시간이 초과되었습니다.");
    }
}
