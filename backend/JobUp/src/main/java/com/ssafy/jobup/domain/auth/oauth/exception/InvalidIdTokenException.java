package com.ssafy.jobup.domain.auth.oauth.exception;

import javax.swing.*;

public class InvalidIdTokenException extends OAuthException {

    public InvalidIdTokenException(String idToken) {
        super("유효하지 않은 id token입니다: %s".formatted(idToken));
    }
}
