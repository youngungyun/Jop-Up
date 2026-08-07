package com.ssafy.jobup.domain.profile.certification.service;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationCatalogResponse;
import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import com.ssafy.jobup.domain.profile.certification.repository.CertificationRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Collections;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class CertificationCatalogServiceTest {

    @Mock
    private CertificationRepository certificationRepository;

    @InjectMocks
    private CertificationCatalogService certificationCatalogService;

    @Test
    @DisplayName("getCertificationList - 전체 자격증 목록을 이름 오름차순으로 응답한다")
    void getCertificationList_returnsAllCertificationsOrderedByName() {
        Certification toeic = createCertification(2L, "TOEIC");
        Certification info = createCertification(1L, "정보처리기사");
        given(certificationRepository.findAllByOrderByNameAsc()).willReturn(List.of(toeic, info));

        List<CertificationCatalogResponse> result = certificationCatalogService.getCertificationList();

        assertThat(result)
                .extracting(CertificationCatalogResponse::id, CertificationCatalogResponse::name)
                .containsExactly(
                        tuple(2L, "TOEIC"),
                        tuple(1L, "정보처리기사")
                );
    }

    @Test
    @DisplayName("getCertificationList - 자격증이 없으면 빈 목록을 응답한다")
    void getCertificationList_returnsEmptyListWhenNoCertifications() {
        given(certificationRepository.findAllByOrderByNameAsc()).willReturn(Collections.emptyList());

        List<CertificationCatalogResponse> result = certificationCatalogService.getCertificationList();

        assertThat(result).isEmpty();
    }

    private Certification createCertification(Long id, String name) {
        Certification certification = Certification.builder()
                .name(name)
                .build();
        ReflectionTestUtils.setField(certification, "id", id);
        return certification;
    }
}
