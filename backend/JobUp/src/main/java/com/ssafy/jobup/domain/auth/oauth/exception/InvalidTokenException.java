package com.ssafy.jobup.domain.auth.oauth.exception;

import com.ssafy.jobup.global.util.TokenPrefixer;

public class InvalidTokenException extends OAuthException {

    public InvalidTokenException(String token) {
        super("유효하지 않은 token입니다: %s".formatted(
                TokenPrefixer.maskPrefix(token)
        ));
    }

    public InvalidTokenException(String token, Throwable cause) {
        super("유효하지 않은 token입니다: %s".formatted(
                TokenPrefixer.maskPrefix(token)
        ), cause);
    }

    /**
     * 완성된 메시지를 그대로 쓰는 하위 클래스용 생성자.
     * <p>
     * public 생성자는 인자를 토큰으로 보고 마스킹하므로, 토큰 원문이 아닌 메시지를 넘길 때는 이쪽을 쓴다.
     * 파라미터 순서로 public 생성자와 구분한다.
     */
    protected InvalidTokenException(Throwable cause, String message) {
        super(message, cause);
    }
}
