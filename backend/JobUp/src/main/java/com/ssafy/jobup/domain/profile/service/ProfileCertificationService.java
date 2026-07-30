package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.exception.AlreadyRegisteredProfileCertificationException;
import com.ssafy.jobup.domain.profile.exception.ProfileCertificationNotFoundException;
import com.ssafy.jobup.domain.profile.repository.CertificationRepository;
import com.ssafy.jobup.domain.profile.repository.ProfileCertificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileCertificationService {

    private final ProfileCertificationRepository profileCertificationRepository;
    private final MemberRepository memberRepository;
    private final CertificationRepository certificationRepository;

    /**
     * 특정 멤버의 자격증 목록 조회
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<CertificationResponse> getCertificationList(Long memberId) {
        List<ProfileCertification> list = profileCertificationRepository
                .findByMemberId(memberId);

        return list.stream().map(
                (element) -> {
                    Long certificationId = element.getCertification().getId();
                    String name = element.getCertification().getName();
                    return new CertificationResponse(certificationId, name, element.getVerifyStatus());
                }
        ).toList();
    }

    @Transactional
    public void registerMemberCertification(Long memberId, Long certificationId) throws
            AlreadyRegisteredProfileCertificationException {
        if (profileCertificationRepository
                .findByMemberIdAndCertificationId(memberId, certificationId).isPresent()) {
            throw new AlreadyRegisteredProfileCertificationException(certificationId);
        }

        var member = memberRepository.getReferenceById(memberId);
        var certification = certificationRepository.getReferenceById(certificationId);

        var profileCertification = ProfileCertification.builder()
                .member(member)
                .certification(certification)
                .build();

        profileCertificationRepository.save(profileCertification);
    }

    @Transactional
    public void deleteMemberCertification(Long memberId, Long certificationId) throws
            ProfileCertificationNotFoundException {
        var profileCertification = profileCertificationRepository
                .findByMemberIdAndCertificationId(memberId, certificationId)
                .orElseThrow(() -> new ProfileCertificationNotFoundException(certificationId));

        profileCertificationRepository.delete(profileCertification);
    }
}
