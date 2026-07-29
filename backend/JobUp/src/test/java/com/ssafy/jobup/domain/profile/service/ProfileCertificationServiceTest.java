package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.entity.Certification;
import com.ssafy.jobup.domain.profile.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.repository.ProfileCertificationRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class ProfileCertificationServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private ProfileCertificationRepository profileCertificationRepository;

    @InjectMocks
    private ProfileCertificationService certificationService;

    @Test
    @DisplayName("getCertificationList - 조회된 자격증들을 id와 이름을 담은 응답으로 변환한다")
    void getCertificationList_returnsCertificationResponsesWithIdAndName() {
        Member member = createMember(MEMBER_ID);
        ProfileCertification first = createProfileCertification(member, createCertification(10L, "정보처리기사"));
        ProfileCertification second = createProfileCertification(member, createCertification(20L, "SQLD"));
        given(profileCertificationRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of(first, second));

        List<CertificationResponse> result = certificationService.getCertificationList(MEMBER_ID);

        assertThat(result)
                .extracting(CertificationResponse::id, CertificationResponse::name)
                .containsExactly(
                        tuple(10L, "정보처리기사"),
                        tuple(20L, "SQLD")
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
