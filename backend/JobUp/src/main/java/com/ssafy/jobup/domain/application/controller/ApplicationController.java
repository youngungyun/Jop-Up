package com.ssafy.jobup.domain.application.controller;

import com.ssafy.jobup.domain.application.dto.ApplicationCreateRequest;
import com.ssafy.jobup.domain.application.dto.ApplicationResponse;
import com.ssafy.jobup.domain.application.dto.ConfirmedApplicantResponse;
import com.ssafy.jobup.domain.application.dto.ScheduleItemResponse;
import com.ssafy.jobup.domain.application.dto.WaitlistItemResponse;
import com.ssafy.jobup.domain.application.service.ApplicationService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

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

    // 신청 취소 (F15) — 확정·제안 중이던 자리는 승계 릴레이로. 멱등.
    @PostMapping("/{id}/cancel")
    public ApplicationResponse cancel(@PathVariable Long id) {
        return applicationService.cancelApplication(id);
    }

    // 승계 제안 수락 (F17) — 예약석 착석. 만료 후엔 409.
    @PostMapping("/{id}/accept")
    public ApplicationResponse accept(@PathVariable Long id) {
        return applicationService.acceptOffer(id);
    }

    // 승계 제안 거절 (F17) — 대기 종료 + 다음 순번에게 릴레이.
    @PostMapping("/{id}/reject")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void reject(@PathVariable Long id) {
        applicationService.rejectOffer(id);
    }

    // 내 대기 목록 (대기 탭) — WAITING + OFFERED(수락 가능). memberId는 JWT 전 임시.
    @GetMapping("/waitlist")
    public List<WaitlistItemResponse> waitlist(@RequestParam Long memberId) {
        return applicationService.getMyWaitlist(memberId);
    }

    // 내 확정 일정 (일정 탭) — 끝난 근무 제외.
    @GetMapping("/schedules")
    public List<ScheduleItemResponse> schedules(@RequestParam Long memberId) {
        return applicationService.getMySchedules(memberId);
    }

    // 공고의 확정 근로자 명단 (구인자 상세 화면). jobPostId는 JWT 전 임시 파라미터.
    @GetMapping("/confirmed")
    public List<ConfirmedApplicantResponse> confirmedApplicants(@RequestParam Long jobPostId) {
        return applicationService.getConfirmedApplicants(jobPostId);
    }
}
