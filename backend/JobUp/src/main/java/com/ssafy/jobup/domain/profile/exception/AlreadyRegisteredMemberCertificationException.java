package com.ssafy.jobup.domain.profile.exception;

public class AlreadyRegisteredMemberCertificationException extends RuntimeException {
    public AlreadyRegisteredMemberCertificationException(Long certificationId) {
        super("이미 등록된 자격증입니다: certID: %s".formatted(certificationId));
    }
}
