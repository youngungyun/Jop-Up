package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.exception.AlreadyRegisteredProfileCertificationException;
import com.ssafy.jobup.domain.profile.exception.ProfileCertificationNotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class ProfileExceptionHandler {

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
