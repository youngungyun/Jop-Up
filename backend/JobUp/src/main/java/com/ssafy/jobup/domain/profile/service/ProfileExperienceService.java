package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileExperience;
import com.ssafy.jobup.domain.profile.repository.ProfileExperienceRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileExperienceService {

    private final ProfileExperienceRepository profileExperienceRepository;

    @Transactional(readOnly = true)
    public List<ExperienceResponse> getExperienceList(Long memberId) {

        List<ProfileExperience> list = profileExperienceRepository
                .findByMemberId(memberId);

        return list.stream().map(
                (element) -> {
                    return new ExperienceResponse(
                            element.getId(),
                            element.getDetails(),
                            element.getWorkMonth()
                    );
                }
        ).toList();
    }
}
