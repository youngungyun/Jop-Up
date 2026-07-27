package com.ssafy.jobup.domain.auth.exception;

public class RoleMismatchException extends RuntimeException {

    public RoleMismatchException() {
        super("이미 다른 역할로 가입된 계정입니다.");
    }
}
