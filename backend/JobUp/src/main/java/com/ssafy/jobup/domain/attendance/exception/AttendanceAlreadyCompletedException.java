package com.ssafy.jobup.domain.attendance.exception;

public class AttendanceAlreadyCompletedException extends RuntimeException {
    public AttendanceAlreadyCompletedException() {
        super("이미 근무를 완료했습니다.");
    }
}
