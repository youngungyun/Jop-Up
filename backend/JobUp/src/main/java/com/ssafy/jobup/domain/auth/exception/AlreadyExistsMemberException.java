package com.ssafy.jobup.domain.auth.exception;

public class AlreadyExistsMemberException extends RuntimeException {

    public AlreadyExistsMemberException() {
        super("이미 가입된 회원입니다.");
    }
}
