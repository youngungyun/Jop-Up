package com.ssafy.jobup.domain.survey.exception;

public class SurveyNotAllowedException extends RuntimeException {

    public SurveyNotAllowedException() {
        super("접근할 수 없는 설문입니다.");
    }
}
