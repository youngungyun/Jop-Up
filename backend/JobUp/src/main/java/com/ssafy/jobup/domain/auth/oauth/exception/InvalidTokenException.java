package com.ssafy.jobup.domain.auth.oauth.exception;

public class InvalidTokenException extends OAuthException {

    public InvalidTokenException(String token) {
        super("유효하지 않은 token입니다: %s".formatted(token));
    }

    public InvalidTokenException(String token, Throwable cause) {
        super("유효하지 않은 token입니다: %s".formatted(token), cause);
    }
}
