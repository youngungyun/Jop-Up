package com.ssafy.jobup.domain.survey.entity;

/**
 * 평가 대기 목록에서 한 근무 기록에 대해 로그인 회원이 어떤 설문을 작성해야 하는지 나타낸다.
 * WORKER = 근로자로서 구인자를 평가, EMPLOYER = 구인자로서 근로자를 평가.
 */
public enum SurveyRole {
    WORKER,
    EMPLOYER
}
