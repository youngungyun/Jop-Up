package com.ssafy.jobup.domain.profile.certification.exception;

public class AlreadyRegisteredProfileCertificationException extends RuntimeException {
    public AlreadyRegisteredProfileCertificationException(Long certificationId) {
        super("이미 등록된 자격증입니다: certID: %d".formatted(certificationId));
    }
}
