package com.ssafy.jobup.domain.attendance.exception;

public class InvalidAttendanceTimeException extends RuntimeException {

    public InvalidAttendanceTimeException(String message) {
        super(message);
    }
}
