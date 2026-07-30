package com.ssafy.jobup.global.security.exception;

import com.ssafy.jobup.global.util.TokenPrefixer;
import org.springframework.security.core.AuthenticationException;

public class InvalidAccessTokenException extends AuthenticationException
        implements AuthenticationErrorSource {

    @Override
    public AuthenticationError authenticationError() {
        return AuthenticationError.INVALID_ACCESS_TOKEN;
    }

    public InvalidAccessTokenException(String token) {
        super("유효하지 않은 access token입니다: %s".formatted(TokenPrefixer.maskPrefix(token)));
    }

    public InvalidAccessTokenException(String token, Throwable cause) {
        super("유효하지 않은 access token입니다: %s".formatted(TokenPrefixer.maskPrefix(token)), cause);
    }
}
