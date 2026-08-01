package com.ssafy.jobup.domain.attendance.exception;

public class AttendanceRecordNotFoundException extends RuntimeException {
    public AttendanceRecordNotFoundException() {
        super("근무 기록이 존재하지 않습니다.");
    }
}
