package com.ssafy.jobup.domain.ai.exception;

/**
 * 사용자가 다른 파일을 선택하면 해결할 수 있는 업로드 오류.
 * 빈 파일, 파일 크기 초과, 허용하지 않은 MIME 타입·확장자, FastAPI의 4xx 응답에 사용한다.
 */
public class InvalidAiFileException extends RuntimeException {

    public InvalidAiFileException(String message) {
        super(message);
    }
}
