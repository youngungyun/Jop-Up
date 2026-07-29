package com.ssafy.jobup.domain.profile.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class ProfileService {

    private final ProfileIntroductionService introductionService;
    private final ProfileExperienceService experienceService;
}
