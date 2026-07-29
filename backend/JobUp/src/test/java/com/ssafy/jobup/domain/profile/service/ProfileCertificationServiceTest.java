package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.entity.Certification;
import com.ssafy.jobup.domain.profile.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.entity.VerifyStatus;
import com.ssafy.jobup.domain.profile.exception.AlreadyRegisteredProfileCertificationException;
import com.ssafy.jobup.domain.profile.exception.ProfileCertificationNotFoundException;
import com.ssafy.jobup.domain.profile.repository.CertificationRepository;
import com.ssafy.jobup.domain.profile.repository.ProfileCertificationRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class ProfileCertificationServiceTest {

    private static final Long MEMBER_ID = 1L;
    private static final Long CERTIFICATION_ID = 10L;

    @Mock
    private ProfileCertificationRepository profileCertificationRepository;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private CertificationRepository certificationRepository;

    @InjectMocks
    private ProfileCertificationService certificationService;

    @Test
    @DisplayName("getCertificationList - 조회된 자격증들을 id, 이름, 인증 상태를 담은 응답으로 변환한다")
    void getCertificationList_returnsCertificationResponsesWithIdAndName() {
        Member member = createMember(MEMBER_ID);
        ProfileCertification first = createProfileCertification(member, createCertification(10L, "정보처리기사"));
        ProfileCertification second = createProfileCertification(member, createCertification(20L, "SQLD"));
        second.updateVerifyStatus(VerifyStatus.VERIFIED);
        given(profileCertificationRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of(first, second));

        List<CertificationResponse> result = certificationService.getCertificationList(MEMBER_ID);

        assertThat(result)
                .extracting(CertificationResponse::certificationId, CertificationResponse::name, CertificationResponse::verifyStatus)
                .containsExactly(
                        tuple(10L, "정보처리기사", VerifyStatus.PENDING),
                        tuple(20L, "SQLD", VerifyStatus.VERIFIED)
                );
    }

    @Test
    @DisplayName("getCertificationList - 조회된 자격증이 없으면 빈 리스트를 반환한다")
    void getCertificationList_noCertifications_returnsEmptyList() {
        given(profileCertificationRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of());

        List<CertificationResponse> result = certificationService.getCertificationList(MEMBER_ID);

        assertThat(result).isEmpty();
    }

    @Test
    @DisplayName("registerMemberCertification - 등록되지 않은 자격증이면 member와 certification을 조회해 저장한다")
    void registerMemberCertification_notRegistered_savesProfileCertification() {
        Member member = createMember(MEMBER_ID);
        Certification certification = createCertification(CERTIFICATION_ID, "정보처리기사");
        given(profileCertificationRepository.findByMemberIdAndCertificationId(MEMBER_ID, CERTIFICATION_ID))
                .willReturn(Optional.empty());
        given(memberRepository.getReferenceById(MEMBER_ID)).willReturn(member);
        given(certificationRepository.getReferenceById(CERTIFICATION_ID)).willReturn(certification);

        certificationService.registerMemberCertification(MEMBER_ID, CERTIFICATION_ID);

        ArgumentCaptor<ProfileCertification> captor = ArgumentCaptor.forClass(ProfileCertification.class);
        verify(profileCertificationRepository).save(captor.capture());
        ProfileCertification saved = captor.getValue();
        assertThat(saved.getMember()).isEqualTo(member);
        assertThat(saved.getCertification()).isEqualTo(certification);
        assertThat(saved.getVerifyStatus()).isEqualTo(VerifyStatus.PENDING);
    }

    @Test
    @DisplayName("registerMemberCertification - 이미 등록된 자격증이면 예외를 던지고 저장하지 않는다")
    void registerMemberCertification_alreadyRegistered_throwsAndDoesNotSave() {
        Member member = createMember(MEMBER_ID);
        ProfileCertification existing = createProfileCertification(member, createCertification(CERTIFICATION_ID, "정보처리기사"));
        given(profileCertificationRepository.findByMemberIdAndCertificationId(MEMBER_ID, CERTIFICATION_ID))
                .willReturn(Optional.of(existing));

        assertThatThrownBy(() -> certificationService.registerMemberCertification(MEMBER_ID, CERTIFICATION_ID))
                .isInstanceOf(AlreadyRegisteredProfileCertificationException.class);

        verify(profileCertificationRepository, never()).save(any());
        verify(memberRepository, never()).getReferenceById(any());
        verify(certificationRepository, never()).getReferenceById(any());
    }

    @Test
    @DisplayName("deleteMemberCertification - 등록된 자격증이면 해당 레코드를 삭제한다")
    void deleteMemberCertification_registered_deletesProfileCertification() {
        Member member = createMember(MEMBER_ID);
        ProfileCertification existing = createProfileCertification(member, createCertification(CERTIFICATION_ID, "정보처리기사"));
        given(profileCertificationRepository.findByMemberIdAndCertificationId(MEMBER_ID, CERTIFICATION_ID))
                .willReturn(Optional.of(existing));

        certificationService.deleteMemberCertification(MEMBER_ID, CERTIFICATION_ID);

        verify(profileCertificationRepository).delete(existing);
    }

    @Test
    @DisplayName("deleteMemberCertification - 등록되지 않은 자격증이면 예외를 던지고 삭제하지 않는다")
    void deleteMemberCertification_notRegistered_throwsAndDoesNotDelete() {
        given(profileCertificationRepository.findByMemberIdAndCertificationId(MEMBER_ID, CERTIFICATION_ID))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> certificationService.deleteMemberCertification(MEMBER_ID, CERTIFICATION_ID))
                .isInstanceOf(ProfileCertificationNotFoundException.class);

        verify(profileCertificationRepository, never()).delete(any());
    }

    private ProfileCertification createProfileCertification(Member member, Certification certification) {
        return ProfileCertification.builder()
                .member(member)
                .certification(certification)
                .build();
    }

    private Certification createCertification(Long id, String name) {
        Certification certification = Certification.builder()
                .name(name)
                .build();
        ReflectionTestUtils.setField(certification, "id", id);
        return certification;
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
