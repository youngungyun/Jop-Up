package com.ssafy.jobup.domain.profile.certification.exception;

public class ProfileCertificationNotFoundException extends RuntimeException {

    public ProfileCertificationNotFoundException(Long certificationId) {
        super("등록되지 않은 자격증입니다: %d".formatted(certificationId));
    }
}
