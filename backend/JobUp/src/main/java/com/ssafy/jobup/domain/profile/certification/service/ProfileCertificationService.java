package com.ssafy.jobup.domain.profile.certification.service;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.certification.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.certification.exception.AlreadyRegisteredProfileCertificationException;
import com.ssafy.jobup.domain.profile.certification.exception.ProfileCertificationNotFoundException;
import com.ssafy.jobup.domain.profile.certification.repository.CertificationRepository;
import com.ssafy.jobup.domain.profile.certification.repository.ProfileCertificationRepository;
import com.ssafy.jobup.domain.profile.support.MemberReferenceResolver;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileCertificationService {

    private final ProfileCertificationRepository profileCertificationRepository;
    private final MemberReferenceResolver memberReferenceResolver;
    private final CertificationRepository certificationRepository;

    /**
     * 특정 멤버의 자격증 목록 조회
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<CertificationResponse> getCertificationList(Long memberId) {
        return profileCertificationRepository.findByMemberId(memberId).stream()
                .map(CertificationResponse::fromEntity)
                .toList();
    }

    /**
     * 소유한 자격증 추가
     * @param memberId 추가할 멤버의 ID
     * @param certificationId 추가할 자격증 ID
     * @throws AlreadyRegisteredProfileCertificationException
     */
    @Transactional
    public void registerMemberCertification(Long memberId, Long certificationId) throws
            AlreadyRegisteredProfileCertificationException {
        if (profileCertificationRepository
                .findByMemberIdAndCertificationId(memberId, certificationId).isPresent()) {
            throw new AlreadyRegisteredProfileCertificationException(certificationId);
        }

        var member = memberReferenceResolver.resolve(memberId);
        var certification = certificationRepository.getReferenceById(certificationId);

        var profileCertification = ProfileCertification.builder()
                .member(member)
                .certification(certification)
                .build();

        profileCertificationRepository.save(profileCertification);
    }

    /**
     * 소유한 자격증 삭제
     * @param memberId 삭제할 멤버의 ID
     * @param certificationId 삭제할 자격증 ID
     * @throws ProfileCertificationNotFoundException
     */
    @Transactional
    public void deleteMemberCertification(Long memberId, Long certificationId) throws
            ProfileCertificationNotFoundException {
        var profileCertification = profileCertificationRepository
                .findByMemberIdAndCertificationId(memberId, certificationId)
                .orElseThrow(() -> new ProfileCertificationNotFoundException(certificationId));

        profileCertificationRepository.delete(profileCertification);
    }
}
