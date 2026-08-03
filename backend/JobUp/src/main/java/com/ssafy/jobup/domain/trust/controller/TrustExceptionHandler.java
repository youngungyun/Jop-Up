package com.ssafy.jobup.domain.trust.controller;

import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * 신뢰 점수 기능의 도메인 예외를 HTTP 응답으로 옮긴다.
 */
@RestControllerAdvice
public class TrustExceptionHandler {

    // 근로자의 신뢰 점수 레코드가 없음 → 404
    @ExceptionHandler(TrustScoreNotFoundException.class)
    public ProblemDetail handleTrustScoreNotFound(TrustScoreNotFoundException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, exception.getMessage()
        );
        problem.setTitle("Trust Score Not Found");
        problem.setProperty("errorCode", "TRUST_SCORE_NOT_FOUND");
        return problem;
    }
}
