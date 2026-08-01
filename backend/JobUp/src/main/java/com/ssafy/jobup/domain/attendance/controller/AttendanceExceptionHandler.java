package com.ssafy.jobup.domain.attendance.controller;

import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceAlreadyCompletedException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNoShowException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNotCheckedInException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.exception.InvalidAttendanceTimeException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * 출퇴근 기능의 도메인 예외를 HTTP 응답으로 옮긴다.
 */
@RestControllerAdvice
public class AttendanceExceptionHandler {

    // 코드가 존재하지 않거나 폐기됨 → 400
    @ExceptionHandler(InvalidAttendanceCodeException.class)
    public ProblemDetail handleInvalidAttendanceCode(InvalidAttendanceCodeException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.BAD_REQUEST, exception.getMessage()
        );
        problem.setTitle("Invalid Attendance Code");
        problem.setProperty("errorCode", "INVALID_ATTENDANCE_CODE");
        return problem;
    }

    // 확정된 근로 내역이 없는 근로자의 스캔 → 404
    @ExceptionHandler(AttendanceRecordNotFoundException.class)
    public ProblemDetail handleAttendanceRecordNotFound(AttendanceRecordNotFoundException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.NOT_FOUND, exception.getMessage()
        );
        problem.setTitle("Attendance Record Not Found");
        problem.setProperty("errorCode", "ATTENDANCE_RECORD_NOT_FOUND");
        return problem;
    }

    // 출근 전에 퇴근을 시도한 경우 → 409
    @ExceptionHandler(AttendanceNotCheckedInException.class)
    public ProblemDetail handleAttendanceNotCheckedIn(AttendanceNotCheckedInException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Not Checked In");
        problem.setProperty("errorCode", "NOT_CHECKED_IN");
        return problem;
    }

    // 이미 근무를 완료한 뒤 다시 출근을 시도한 경우 → 409
    @ExceptionHandler(AttendanceAlreadyCompletedException.class)
    public ProblemDetail handleAttendanceAlreadyCompleted(AttendanceAlreadyCompletedException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Attendance Already Completed");
        problem.setProperty("errorCode", "ALREADY_COMPLETED");
        return problem;
    }

    // 이미 노쇼 처리된 근무에 출/퇴근을 시도한 경우 → 409
    @ExceptionHandler(AttendanceNoShowException.class)
    public ProblemDetail handleAttendanceNoShow(AttendanceNoShowException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT, exception.getMessage()
        );
        problem.setTitle("Marked As No-Show");
        problem.setProperty("errorCode", "MARKED_NO_SHOW");
        return problem;
    }

    // 근무 시작/종료 시각 기준 유효 시간대를 벗어난 출/퇴근 시도 → 400
    @ExceptionHandler(InvalidAttendanceTimeException.class)
    public ProblemDetail handleInvalidAttendanceTime(InvalidAttendanceTimeException exception) {
        var problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.BAD_REQUEST, exception.getMessage()
        );
        problem.setTitle("Invalid Attendance Time");
        problem.setProperty("errorCode", "INVALID_ATTENDANCE_TIME");
        return problem;
    }
}
