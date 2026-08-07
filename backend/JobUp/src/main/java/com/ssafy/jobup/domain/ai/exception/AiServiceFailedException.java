package com.ssafy.jobup.domain.ai.exception;

/** Raised when the configured AI processing path is unavailable or fails. */
public class AiServiceFailedException extends RuntimeException {

    public AiServiceFailedException() {
        super("AI 서비스를 호출할 수 없습니다.");
    }

    public AiServiceFailedException(String message) {
        super(message);
    }

    public AiServiceFailedException(String message, Throwable cause) {
        super(message, cause);
    }
}
