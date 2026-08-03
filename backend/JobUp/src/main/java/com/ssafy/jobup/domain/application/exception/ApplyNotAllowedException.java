package com.ssafy.jobup.domain.application.exception;

/** 마감·취소된 공고에 신청 시도 → 409. */
public class ApplyNotAllowedException extends RuntimeException {

    public ApplyNotAllowedException() {
        super("신청할 수 없는 공고입니다.");
    }
}
