package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.exception.AlreadyRegisteredMemberCertificationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class ProfileExceptionHandler {

    @ExceptionHandler(AlreadyRegisteredMemberCertificationException.class)
    public ProblemDetail AlreadyRegisteredMemberCertificationException(
            AlreadyRegisteredMemberCertificationException exception
    ) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, "이미 등록된 자격증입니다."
        );
        problem.setTitle("Registered Certification");
        return problem;
    }
}
