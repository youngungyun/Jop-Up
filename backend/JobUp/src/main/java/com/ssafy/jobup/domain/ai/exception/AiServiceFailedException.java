package com.ssafy.jobup.domain.ai.exception;

/**
 * 사용자가 파일을 고쳐도 해결할 수 없는 FastAPI 연동 실패.
 * 연결 거부, 읽기 타임아웃, FastAPI 5xx, 빈 응답일 때 발생한다.
 */
public class AiServiceFailedException extends RuntimeException {

    public AiServiceFailedException() {
        super("AI 서비스를 호출할 수 없습니다.");
    }
}
