package com.ssafy.jobup.global.security.exception;

import org.jspecify.annotations.Nullable;
import org.springframework.security.core.AuthenticationException;

public class InvalidAccessTokenException extends AuthenticationException {

    public InvalidAccessTokenException(String token) {
        super("유효하지 않은 access token입니다: %s".formatted(token));
    }

    public InvalidAccessTokenException(String token, Throwable cause) {
        super("유효하지 않은 access token입니다: %s".formatted(token), cause);
    }
}
