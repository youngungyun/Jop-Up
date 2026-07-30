package com.ssafy.jobup.domain.profile.experience.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.experience.entity.ProfileExperience;
import com.ssafy.jobup.domain.profile.experience.exception.ProfileExperienceNotFoundException;
import com.ssafy.jobup.domain.profile.experience.repository.ProfileExperienceRepository;
import com.ssafy.jobup.domain.profile.support.MemberReferenceResolver;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileExperienceService {

    private final ProfileExperienceRepository profileExperienceRepository;
    private final MemberReferenceResolver memberReferenceResolver;

    /**
     * 특정 멤버의 경력 목록 조회
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<ExperienceResponse> getExperienceList(Long memberId) {
        return profileExperienceRepository.findByMemberId(memberId).stream()
                .map(ExperienceResponse::fromEntity)
                .toList();
    }

    /**
     * 자신의 경력 추가
     * @param memberId 추가할 멤버 ID
     * @param details 경력 세부 사항
     * @param workMonth 근무 개월
     */
    @Transactional
    public void addMemberExperience(Long memberId, String details, Integer workMonth) {
        Member member = memberReferenceResolver.resolve(memberId);
        ProfileExperience experience = ProfileExperience.builder()
                .member(member)
                .details(details)
                .workMonth(workMonth)
                .build();

        profileExperienceRepository.save(experience);
    }

    /**
     * 등록한 경력 삭제
     * @param memberId 삭제할 멤버 ID
     * @param experienceId 경력 ID
     */
    @Transactional
    public void removeMemberExperience(Long memberId, Long experienceId) {
        var profileExperience = profileExperienceRepository
                .findByIdAndMemberId(experienceId, memberId)
                .orElseThrow(() -> new ProfileExperienceNotFoundException(experienceId));

        profileExperienceRepository.delete(profileExperience);
    }
}
