package com.ssafy.jobup.domain.attendance.exception;

public class AttendanceNoShowException extends RuntimeException {
    public AttendanceNoShowException() {
        super("노쇼 처리된 근무입니다.");
    }
}
