package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileExperience;
import com.ssafy.jobup.domain.profile.repository.ProfileExperienceRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class ProfileExperienceServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private ProfileExperienceRepository profileExperienceRepository;

    @Mock
    private MemberRepository memberRepository;

    @InjectMocks
    private ProfileExperienceService experienceService;

    @Test
    @DisplayName("getExperienceList - 조회된 경력들을 id, 설명, 개월수를 담은 응답으로 변환한다")
    void getExperienceList_returnsExperienceResponsesWithIdDetailsAndWorkMonth() {
        Member member = createMember(MEMBER_ID);
        ProfileExperience first = createProfileExperience(1L, member, "백엔드 개발", 12);
        ProfileExperience second = createProfileExperience(2L, member, "프론트엔드 개발", 6);
        given(profileExperienceRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of(first, second));

        List<ExperienceResponse> result = experienceService.getExperienceList(MEMBER_ID);

        assertThat(result)
                .extracting(ExperienceResponse::experienceId, ExperienceResponse::details, ExperienceResponse::workMonth)
                .containsExactly(
                        tuple(1L, "백엔드 개발", 12),
                        tuple(2L, "프론트엔드 개발", 6)
                );
    }

    @Test
    @DisplayName("getExperienceList - 조회된 경력이 없으면 빈 리스트를 반환한다")
    void getExperienceList_noExperiences_returnsEmptyList() {
        given(profileExperienceRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of());

        List<ExperienceResponse> result = experienceService.getExperienceList(MEMBER_ID);

        assertThat(result).isEmpty();
    }

    @Test
    @DisplayName("addMemberExperience - member를 조회해 경력을 생성하고 저장한다")
    void addMemberExperience_savesProfileExperienceWithMemberDetailsAndWorkMonth() {
        Member member = createMember(MEMBER_ID);
        given(memberRepository.getReferenceById(MEMBER_ID)).willReturn(member);

        experienceService.addMemberExperience(MEMBER_ID, "백엔드 개발", 12);

        ArgumentCaptor<ProfileExperience> captor = ArgumentCaptor.forClass(ProfileExperience.class);
        verify(profileExperienceRepository).save(captor.capture());
        ProfileExperience saved = captor.getValue();
        assertThat(saved.getMember()).isEqualTo(member);
        assertThat(saved.getDetails()).isEqualTo("백엔드 개발");
        assertThat(saved.getWorkMonth()).isEqualTo(12);
    }

    private ProfileExperience createProfileExperience(Long id, Member member, String details, Integer workMonth) {
        ProfileExperience experience = ProfileExperience.builder()
                .member(member)
                .details(details)
                .workMonth(workMonth)
                .build();
        ReflectionTestUtils.setField(experience, "id", id);
        return experience;
    }

    private Member createMember(Long memberId) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }
}
