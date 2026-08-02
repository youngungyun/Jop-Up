package com.ssafy.jobup.domain.attendance.code.exception;


public class AttendanceCodeAccessDeniedException extends RuntimeException {
    public AttendanceCodeAccessDeniedException() {
        super("자신이 등록한 공고만 조회할 수 있습니다.");
    }
}
