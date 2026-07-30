package com.ssafy.jobup.domain.profile.experience.controller;

import com.ssafy.jobup.domain.profile.experience.exception.ProfileExperienceNotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * 경력 기능의 도메인 예외를 HTTP 응답으로 옮긴다.
 */
@RestControllerAdvice
public class ProfileExperienceExceptionHandler {

    @ExceptionHandler(ProfileExperienceNotFoundException.class)
    public ProblemDetail handleProfileExperienceNotFoundException(
            ProfileExperienceNotFoundException exception
    ) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, "등록되지 않은 경력입니다."
        );
        problem.setTitle("Unregistered Experience");
        return problem;
    }
}
