package com.ssafy.jobup.global.security.exception;

import com.ssafy.jobup.global.util.TokenPrefixer;
import org.springframework.security.core.AuthenticationException;

public class ExpiredAccessTokenException extends AuthenticationException
        implements AuthenticationErrorSource {

    @Override
    public AuthenticationError authenticationError() {
        return AuthenticationError.EXPIRED_ACCESS_TOKEN;
    }

    public ExpiredAccessTokenException(String token) {
        super("만료된 토큰입니다: %s".formatted(TokenPrefixer.maskPrefix(token)));
    }

    public ExpiredAccessTokenException(String token, Throwable cause) {
        super("만료된 토큰입니다: %s".formatted(TokenPrefixer.maskPrefix(token)), cause);
    }
}
