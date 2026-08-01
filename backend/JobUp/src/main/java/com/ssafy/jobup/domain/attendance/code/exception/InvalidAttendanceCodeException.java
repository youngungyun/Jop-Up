package com.ssafy.jobup.domain.attendance.code.exception;

public class InvalidAttendanceCodeException extends RuntimeException {
    public InvalidAttendanceCodeException(String code) {
        super("유효하지 않은 출퇴근 코드입니다: %s".formatted(code));
    }
}
