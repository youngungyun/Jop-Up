package com.ssafy.jobup.domain.application.controller;

import com.ssafy.jobup.domain.application.dto.ApplicationCreateRequest;
import com.ssafy.jobup.domain.application.dto.ApplicationResponse;
import com.ssafy.jobup.domain.application.service.ApplicationService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 공고 지원 API (F13·F14·F16). */
@RestController
@RequestMapping("/api/applications")
@RequiredArgsConstructor
public class ApplicationController {

    private final ApplicationService applicationService;

    // 신청 — 자리 있으면 즉시 확정, 없으면 대기열 등록. 재클릭·재신청 멱등.
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ApplicationResponse apply(@RequestBody ApplicationCreateRequest request) {
        return applicationService.apply(request);
    }
}
