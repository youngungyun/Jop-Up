package com.ssafy.jobup.domain.auth.jwt.exception;

import com.ssafy.jobup.global.util.TokenPrefixer;

public class JwtParseException extends RuntimeException {

    public JwtParseException(String token) {
        super("JWT 토큰 파싱에 실패했습니다: %s".formatted(
                TokenPrefixer.maskPrefix(token)
        ));
    }

    public JwtParseException(String token, Throwable cause) {
        super("JWT 토큰 파싱에 실패했습니다: %s".formatted(
                TokenPrefixer.maskPrefix(token)
        ), cause);
    }
}
