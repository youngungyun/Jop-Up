package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.certification.entity.VerifyStatus;
import com.ssafy.jobup.domain.profile.certification.service.ProfileCertificationService;
import com.ssafy.jobup.domain.profile.dto.response.ModuleProfileResponse;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.experience.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.introduction.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.introduction.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkConditionService;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkTimeService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class ProfileServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private ProfileIntroductionService introductionService;

    @Mock
    private ProfileCertificationService certificationService;

    @Mock
    private ProfileExperienceService experienceService;

    @Mock
    private PreferWorkTimeService workTimeService;

    @Mock
    private PreferWorkConditionService workConditionService;

    @InjectMocks
    private ProfileService profileService;

    @Test
    @DisplayName("getModuleProfiles - 멤버가 존재하면 각 모듈 조회 결과를 통합해 리턴한다")
    void getModuleProfiles_existingMember_returnsAggregatedProfile() {
        given(memberRepository.existsById(MEMBER_ID)).willReturn(true);

        IntroductionResponse introduction = new IntroductionResponse("안녕하세요");
        List<CertificationResponse> certifications = List.of(new CertificationResponse(1L, "정보처리기사", VerifyStatus.VERIFIED));
        List<ExperienceResponse> experiences = List.of(new ExperienceResponse(1L, "백엔드 개발", 12));
        List<WorkTimeResponse> workTimes = List.of(new WorkTimeResponse(1L, "FULL_TIME", "풀타임"));
        List<WorkConditionResponse> workConditions = List.of(new WorkConditionResponse(1L, "REMOTE", "재택근무"));

        given(introductionService.getIntroduction(MEMBER_ID)).willReturn(introduction);
        given(certificationService.getCertificationList(MEMBER_ID)).willReturn(certifications);
        given(experienceService.getExperienceList(MEMBER_ID)).willReturn(experiences);
        given(workTimeService.getPreferWorkTimeList(MEMBER_ID)).willReturn(workTimes);
        given(workConditionService.getPreferWorkConditionList(MEMBER_ID)).willReturn(workConditions);

        ModuleProfileResponse result = profileService.getModuleProfiles(MEMBER_ID);

        assertThat(result.introduction()).isEqualTo(introduction);
        assertThat(result.certificationList()).isEqualTo(certifications);
        assertThat(result.experienceList()).isEqualTo(experiences);
        assertThat(result.preferWorkTimeList()).isEqualTo(workTimes);
        assertThat(result.preferWorkConditionList()).isEqualTo(workConditions);
    }

    @Test
    @DisplayName("getModuleProfiles - 멤버가 존재하지 않으면 MemberNotFoundException 을 던지고 각 모듈은 조회하지 않는다")
    void getModuleProfiles_missingMember_throwsAndSkipsModuleLookup() {
        given(memberRepository.existsById(MEMBER_ID)).willReturn(false);

        assertThatThrownBy(() -> profileService.getModuleProfiles(MEMBER_ID))
                .isInstanceOf(MemberNotFoundException.class);

        verify(introductionService, never()).getIntroduction(any());
        verify(certificationService, never()).getCertificationList(any());
        verify(experienceService, never()).getExperienceList(any());
        verify(workTimeService, never()).getPreferWorkTimeList(any());
        verify(workConditionService, never()).getPreferWorkConditionList(any());
    }

    @Test
    @DisplayName("getMemberModuleProfiles - 멤버 존재 여부를 확인하지 않고 각 모듈 조회 결과를 통합해 리턴한다")
    void getMemberModuleProfiles_returnsAggregatedProfileWithoutMemberCheck() {
        IntroductionResponse introduction = new IntroductionResponse("");
        given(introductionService.getIntroduction(MEMBER_ID)).willReturn(introduction);
        given(certificationService.getCertificationList(MEMBER_ID)).willReturn(List.of());
        given(experienceService.getExperienceList(MEMBER_ID)).willReturn(List.of());
        given(workTimeService.getPreferWorkTimeList(MEMBER_ID)).willReturn(List.of());
        given(workConditionService.getPreferWorkConditionList(MEMBER_ID)).willReturn(List.of());

        ModuleProfileResponse result = profileService.getMemberModuleProfiles(MEMBER_ID);

        assertThat(result.introduction()).isEqualTo(introduction);
        assertThat(result.certificationList()).isEmpty();
        assertThat(result.experienceList()).isEmpty();
        assertThat(result.preferWorkTimeList()).isEmpty();
        assertThat(result.preferWorkConditionList()).isEmpty();
        verify(memberRepository, never()).existsById(any());
    }
}
