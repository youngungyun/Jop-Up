package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class SurveyExceptionHandler {

    // 자신의 근무가 아니거나 퇴근 전인 근무에 설문 제출 시도
    @ExceptionHandler(SurveyNotAllowedException.class)
    public ProblemDetail handleSurveyNotAllowedException(SurveyNotAllowedException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.FORBIDDEN, exception.getMessage()
        );
        problem.setTitle("Survey Not Allowed");
        problem.setProperty("errorCode", "SURVEY_NOT_ALLOWED");
        return problem;
    }

    // 이미 해당 근무에 설문이 등록됨
    @ExceptionHandler(SurveyAlreadySubmittedException.class)
    public ProblemDetail handleSurveyAlreadySubmittedException(SurveyAlreadySubmittedException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Survey Already Submitted");
        problem.setProperty("errorCode", "SURVEY_ALREADY_SUBMITTED");
        return problem;
    }
}
