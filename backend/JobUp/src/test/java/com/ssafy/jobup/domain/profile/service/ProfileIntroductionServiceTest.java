package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileIntroduction;
import com.ssafy.jobup.domain.profile.repository.ProfileIntroductionRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class ProfileIntroductionServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private ProfileIntroductionRepository introductionRepository;

    @InjectMocks
    private ProfileIntroductionService introductionService;

    @Test
    @DisplayName("getIntroduction - 등록된 자기소개가 있으면 그 내용을 리턴한다")
    void getIntroduction_existingIntroduction_returnsContent() {
        ProfileIntroduction existing = createProfileIntroduction("안녕하세요", createMember(MEMBER_ID));
        given(introductionRepository.findByMemberId(MEMBER_ID))
                .willReturn(Optional.of(existing));

        IntroductionResponse result = introductionService.getIntroduction(MEMBER_ID);

        assertThat(result.introduction()).isEqualTo("안녕하세요");
    }

    @Test
    @DisplayName("getIntroduction - 최초 입력 전이라 엔티티가 없으면 빈 문자열을 리턴한다")
    void getIntroduction_noEntity_returnsEmptyString() {
        given(introductionRepository.findByMemberId(MEMBER_ID))
                .willReturn(Optional.empty());

        IntroductionResponse result = introductionService.getIntroduction(MEMBER_ID);

        assertThat(result.introduction()).isEmpty();
    }

    @Test
    @DisplayName("getIntroduction - 엔티티는 있으나 자기소개가 null이면 빈 문자열을 리턴한다")
    void getIntroduction_nullIntroduction_returnsEmptyString() {
        ProfileIntroduction existing = createProfileIntroduction(null, createMember(MEMBER_ID));
        given(introductionRepository.findByMemberId(MEMBER_ID))
                .willReturn(Optional.of(existing));

        IntroductionResponse result = introductionService.getIntroduction(MEMBER_ID);

        assertThat(result.introduction()).isEmpty();
    }

    @Test
    @DisplayName("modify - 기존 자기소개가 있으면 엔티티를 수정만 하고 save/getReferenceById는 호출하지 않는다")
    void modify_existingIntroduction_updatesEntityWithoutSave() {
        ProfileIntroduction existing = createProfileIntroduction("이전 자기소개", createMember(MEMBER_ID));
        given(introductionRepository.findByMemberId(MEMBER_ID))
                .willReturn(Optional.of(existing));

        introductionService.modify(MEMBER_ID, "새로운 자기소개");

        assertThat(existing.getIntroduction()).isEqualTo("새로운 자기소개");
        verify(introductionRepository, never()).save(any());
        verify(memberRepository, never()).getReferenceById(any());
    }

    @Test
    @DisplayName("modify - 기존 자기소개가 없으면 member 참조로 새 엔티티를 생성해 저장한다")
    void modify_noExistingIntroduction_createsAndSavesNewEntity() {
        Member member = createMember(MEMBER_ID);
        given(introductionRepository.findByMemberId(MEMBER_ID))
                .willReturn(Optional.empty());
        given(memberRepository.getReferenceById(MEMBER_ID)).willReturn(member);

        introductionService.modify(MEMBER_ID, "새로운 자기소개");

        ArgumentCaptor<ProfileIntroduction> captor = ArgumentCaptor.forClass(ProfileIntroduction.class);
        verify(introductionRepository).save(captor.capture());
        ProfileIntroduction saved = captor.getValue();
        assertThat(saved.getIntroduction()).isEqualTo("새로운 자기소개");
        assertThat(saved.getMember()).isEqualTo(member);
    }

    private ProfileIntroduction createProfileIntroduction(String introduction, Member member) {
        return ProfileIntroduction.builder()
                .introduction(introduction)
                .member(member)
                .build();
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
