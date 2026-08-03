package com.ssafy.jobup.domain.trust.exception;

public class TrustScoreNotFoundException extends RuntimeException {

    public TrustScoreNotFoundException(Long workerId) {
        super("신뢰 점수를 찾을 수 없습니다: %d".formatted(workerId));
    }
}

