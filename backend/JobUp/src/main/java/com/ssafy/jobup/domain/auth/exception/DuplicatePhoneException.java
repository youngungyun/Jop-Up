package com.ssafy.jobup.domain.auth.exception;

public class DuplicatePhoneException extends RuntimeException {

    public DuplicatePhoneException() {
        super("이미 가입된 전화번호입니다.");
    }
}
