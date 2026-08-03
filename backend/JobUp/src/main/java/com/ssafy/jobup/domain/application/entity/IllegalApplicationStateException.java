package com.ssafy.jobup.domain.application.entity;

/**
 * 허용되지 않은 신청 상태 전이. 주로 클라이언트 화면이 낡아 실제 상태와 어긋날 때 발생한다.
 * GlobalExceptionHandler에서 409로 변환한다 (IllegalStateTransitionException과 같은 패턴).
 */
public class IllegalApplicationStateException extends RuntimeException {

    public IllegalApplicationStateException(ApplicationStatus from, ApplicationStatus to) {
        super("신청 상태를 " + from + "에서 " + to + "(으)로 바꿀 수 없습니다.");
    }
}
