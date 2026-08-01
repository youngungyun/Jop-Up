package com.ssafy.jobup.domain.jobpost.exception;

public class JobPostNotFoundException extends RuntimeException {
    public JobPostNotFoundException() {
        super("존재하지 않는 공고입니다.");
    }
}
