package com.ssafy.jobup.domain.profile.experience.exception;

public class ProfileExperienceNotFoundException extends RuntimeException {

    public ProfileExperienceNotFoundException(Long experienceId) {
        super("등록되지 않은 경력입니다: %d".formatted(experienceId));
    }
}
