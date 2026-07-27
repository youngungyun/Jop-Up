package com.ssafy.jobup.global.security.exception;

import org.jspecify.annotations.Nullable;
import org.springframework.security.core.AuthenticationException;

public class ExpiredAccessTokenException extends AuthenticationException {

    public ExpiredAccessTokenException(String token) {
        super("만료된 토큰입니다: %s".formatted(token));
    }

    public ExpiredAccessTokenException(String token, Throwable cause) {
        super("만료된 토큰입니다: %s".formatted(token), cause);
    }
}
