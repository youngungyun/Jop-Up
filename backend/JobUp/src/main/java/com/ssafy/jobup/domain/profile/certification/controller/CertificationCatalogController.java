package com.ssafy.jobup.domain.profile.certification.controller;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationCatalogResponse;
import com.ssafy.jobup.domain.profile.certification.service.CertificationCatalogService;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@Tag(name = "Certification Catalog", description = "자격증 목록 API")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class CertificationCatalogController {

    private final CertificationCatalogService catalogService;

    @GetMapping("/certification")
    public List<CertificationCatalogResponse> getCertificationList() {
        return catalogService.getCertificationList();
    }
}
