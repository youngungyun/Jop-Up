package com.ssafy.jobup.domain.survey.exception;

public class SurveyAlreadySubmittedException extends RuntimeException {

    public SurveyAlreadySubmittedException() {
        super("이미 등록된 설문입니다.");
    }
}
