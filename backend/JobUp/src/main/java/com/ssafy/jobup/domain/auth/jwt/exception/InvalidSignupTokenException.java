package com.ssafy.jobup.domain.auth.jwt.exception;

public class InvalidSignupTokenException extends RuntimeException {
    public InvalidSignupTokenException(String token) {
        super("유효하지 않은 signup token입니다: %s".formatted(token));
    }
}
