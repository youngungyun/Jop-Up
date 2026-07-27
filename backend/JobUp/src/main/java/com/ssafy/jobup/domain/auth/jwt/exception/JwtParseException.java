package com.ssafy.jobup.domain.auth.jwt.exception;

public class JwtParseException extends RuntimeException {

    public JwtParseException(String token) {
        super("JWT 토큰 파싱에 실패했습니다: %s".formatted(token));
    }

    public JwtParseException(String token, Throwable cause) {
        super("JWT 토큰 파싱에 실패했습니다: %s".formatted(token), cause);
    }
}
