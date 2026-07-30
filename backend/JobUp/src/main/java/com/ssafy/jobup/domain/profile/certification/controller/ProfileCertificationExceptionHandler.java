package com.ssafy.jobup.domain.profile.certification.controller;

import com.ssafy.jobup.domain.profile.certification.exception.AlreadyRegisteredProfileCertificationException;
import com.ssafy.jobup.domain.profile.certification.exception.ProfileCertificationNotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * 자격증 기능의 도메인 예외를 HTTP 응답으로 옮긴다.
 * 기능별로 advice 를 나눈 이유: 자격증 규칙이 바뀔 때 다른 기능의 응답 변환을 열어보지 않게 한다.
 */
@RestControllerAdvice
public class ProfileCertificationExceptionHandler {

    @ExceptionHandler(AlreadyRegisteredProfileCertificationException.class)
    public ProblemDetail handleAlreadyRegisteredMemberCertificationException(
            AlreadyRegisteredProfileCertificationException exception
    ) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, "이미 등록된 자격증입니다."
        );
        problem.setTitle("Registered Certification");
        return problem;
    }

    @ExceptionHandler(ProfileCertificationNotFoundException.class)
    public ProblemDetail handleProfileCertificationNotFoundException(
            ProfileCertificationNotFoundException exception
    ) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, "등록되지 않은 자격증입니다."
        );
        problem.setTitle("Unregistered Certification");
        return problem;
    }
}
