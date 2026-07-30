package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileExperience;
import com.ssafy.jobup.domain.profile.exception.ProfileExperienceNotFoundException;
import com.ssafy.jobup.domain.profile.repository.ProfileExperienceRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileExperienceService {

    private final ProfileExperienceRepository profileExperienceRepository;
    private final MemberRepository memberRepository;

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

    @Transactional
    public void addMemberExperience(Long memberId, String details, Integer workMonth) {
        Member member = memberRepository.getReferenceById(memberId);
        ProfileExperience experience = ProfileExperience.builder()
                .member(member)
                .details(details)
                .workMonth(workMonth)
                .build();

        profileExperienceRepository.save(experience);
    }

    @Transactional
    public void removeMemberExperience(Long memberId, Long experienceId) {
        var profileExperience = profileExperienceRepository
                .findByIdAndMemberId(experienceId, memberId)
                .orElseThrow(() -> new ProfileExperienceNotFoundException(experienceId));

        profileExperienceRepository.delete(profileExperience);
    }
}
