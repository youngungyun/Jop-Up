package com.ssafy.jobup.domain.application.exception;

/** 만료됐거나 이미 처리된 승계 제안에 응답 시도 → 409. */
public class OfferNotAcceptableException extends RuntimeException {

    public OfferNotAcceptableException() {
        super("수락할 수 없는 제안입니다. 이미 만료됐거나 처리됐어요.");
    }
}
