package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.certification.service.ProfileCertificationService;
import com.ssafy.jobup.domain.profile.dto.response.ModuleProfileResponse;
import com.ssafy.jobup.domain.profile.experience.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.introduction.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkConditionService;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkTimeService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProfileService {

    private final MemberRepository memberRepository;
    private final ProfileIntroductionService introductionService;
    private final ProfileCertificationService  certificationService;
    private final ProfileExperienceService experienceService;
    private final PreferWorkTimeService workTimeService;
    private final PreferWorkConditionService workConditionService;

    @Transactional(readOnly = true)
    public ModuleProfileResponse getModuleProfiles(Long memberId) {
        if (!memberRepository.existsById(memberId)) {
            throw new MemberNotFoundException();
        }
        return getMemberModuleProfiles(memberId);
    }

    /**
     * 해당 멤버의 모듈형 프로필(자기소개, 자격증, 경력, 선호 근무 통합 조회)
     * @param memberId 멤버의 ID
     * @return
     */
    @Transactional(readOnly = true)
    public ModuleProfileResponse getMemberModuleProfiles(Long memberId) {
        return new ModuleProfileResponse(
                introductionService.getIntroduction(memberId),
                certificationService.getCertificationList(memberId),
                experienceService.getExperienceList(memberId),
                workTimeService.getPreferWorkTimeList(memberId),
                workConditionService.getPreferWorkConditionList(memberId)
        );
    }
}
