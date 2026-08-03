package com.ssafy.jobup.domain.attendance.code.controller;

import com.ssafy.jobup.domain.attendance.code.exception.AttendanceCodeAccessDeniedException;
import com.ssafy.jobup.domain.jobpost.exception.JobPostNotFoundException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice(assignableTypes = AttendanceCodeController.class)
public class AttendanceCodeExceptionHandler {

    // 자신이 등록한 공고가 아닌 경우 → 403
    @ExceptionHandler(AttendanceCodeAccessDeniedException.class)
    public ProblemDetail handleAttendanceCodeAccessDenied(AttendanceCodeAccessDeniedException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.FORBIDDEN, exception.getMessage()
        );
        problem.setTitle("Attendance Code Access Denied");
        problem.setProperty("errorCode", "ATTENDANCE_CODE_ACCESS_DENIED");
        return problem;
    }

    // 존재하지 않는 공고를 조회한 경우 → 404
    @ExceptionHandler(JobPostNotFoundException.class)
    public ProblemDetail handleJobPostNotFound(JobPostNotFoundException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, exception.getMessage()
        );
        problem.setTitle("Job Post Not Found");
        problem.setProperty("errorCode", "JOB_POST_NOT_FOUND");
        return problem;
    }
}
