package com.ssafy.jobup.domain.auth.controller;

import com.ssafy.jobup.domain.auth.exception.AlreadyExistsMemberException;
import com.ssafy.jobup.domain.auth.exception.DuplicatePhoneException;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.oauth.exception.InternalProviderException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@Slf4j
@RestControllerAdvice
public class AuthExceptionHandler {

    @ExceptionHandler(InvalidTokenException.class)
    public ProblemDetail handleInvalidTokenException(InvalidTokenException exception) {
        log.error("Invalid Token Error: {}", exception.getMessage());
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.UNAUTHORIZED, "유효하지 않은 토큰입니다."
        );
        problem.setTitle("Invalid Token");
        return problem;
    }

    @ExceptionHandler(InternalProviderException.class)
    public ProblemDetail handleInternalProviderException(InternalProviderException exception) {
        log.error("OAuth Provider Error: {}", exception.getMessage());
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.INTERNAL_SERVER_ERROR, "서버에 문제가 발생했습니다."
        );
        problem.setTitle("OAuth Provider Error");
        return problem;
    }

    @ExceptionHandler(DuplicatePhoneException.class)
    public ProblemDetail handleDuplicatePhoneException(DuplicatePhoneException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Duplicate Phone");
        return problem;
    }

    @ExceptionHandler(MemberNotFoundException.class)
    public ProblemDetail handleMemberNotFoundException(MemberNotFoundException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, exception.getMessage()
        );
        problem.setTitle("Non-existent Member");
        return problem;
    }

    @ExceptionHandler(AlreadyExistsMemberException.class)
    public ProblemDetail handleAlreadyExistsMemberException(AlreadyExistsMemberException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Exists Member");
        return problem;
    }

    @ExceptionHandler(RoleMismatchException.class)
    public ProblemDetail handleRoleMismatchException(RoleMismatchException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Role Mismatched");
        return problem;
    }

    @ExceptionHandler(OAuthException.class)
    public ProblemDetail handleOAuthException(OAuthException exception) {
        log.error("Unknown OAuth Error: {}", exception.getMessage());
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.BAD_REQUEST, "알 수 없는 에러가 발생했습니다."
        );
        problem.setTitle("OAuth Error");
        return problem;
    }
}
