package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.entity.ProfileCertification;
import com.ssafy.jobup.domain.profile.repository.ProfileCertificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ProfileCertificationService {

    private final ProfileCertificationRepository profileCertificationRepository;

    /**
     * 특정 멤버의 자격증 목록 조회
     * @param memberId
     * @return
     */
    public List<CertificationResponse> getCertificationList(Long memberId) {
        List<ProfileCertification> list = profileCertificationRepository
                .findByMemberId(memberId);

        return list.stream().map(
                (element) -> {
                    Long certificationId = element.getCertification().getId();
                    String name = element.getCertification().getName();
                    return new CertificationResponse(certificationId, name);
                }
        ).toList();
    }
}
