package com.ssafy.jobup.domain.attendance.exception;

public class AttendanceNotCheckedInException extends RuntimeException {
    public AttendanceNotCheckedInException() {
        super("출근 처리가 되지 않았습니다.");
    }
}
