package com.ssafy.jobup.domain.profile.certification.service;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationCatalogResponse;
import com.ssafy.jobup.domain.profile.certification.repository.CertificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@RequiredArgsConstructor
public class CertificationCatalogService {

    private final CertificationRepository certificationRepository;

    public List<CertificationCatalogResponse> getCertificationList() {
        return certificationRepository.findAllByOrderByNameAsc()
                .stream()
                .map(CertificationCatalogResponse::fromEntity)
                .toList();
    }
}
