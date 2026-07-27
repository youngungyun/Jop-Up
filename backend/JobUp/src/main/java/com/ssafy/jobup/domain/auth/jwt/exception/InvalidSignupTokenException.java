package com.ssafy.jobup.domain.auth.jwt.exception;

import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;

public class InvalidSignupTokenException extends InvalidTokenException {
    public InvalidSignupTokenException(String token) {
        super("유효하지 않은 signup token입니다: %s".formatted(token));
    }

    public InvalidSignupTokenException(String token, Throwable cause) {
        super("유효하지 않은 signup token입니다: %s".formatted(token), cause);
    }
}
