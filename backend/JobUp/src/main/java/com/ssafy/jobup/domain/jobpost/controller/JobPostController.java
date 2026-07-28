package com.ssafy.jobup.domain.jobpost.controller;

import com.ssafy.jobup.domain.jobpost.dto.JobPostCreateRequest;
import com.ssafy.jobup.domain.jobpost.dto.JobPostResponse;
import com.ssafy.jobup.domain.jobpost.dto.JobPostUpdateRequest;
import com.ssafy.jobup.domain.jobpost.service.JobPostService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.net.URI;
import java.util.List;

/**
 * 공고 REST API.
 * 구인자: 생성/수정/취소 (F04~F07)  |  구직자: 목록/상세 조회 (F09, F11)
 */
@RestController
@RequestMapping("/api/job-posts")
@RequiredArgsConstructor
public class JobPostController {
    private final JobPostService jobPostService;

    // 공고 생성 → 201 Created + Location 헤더
    @PostMapping
    public ResponseEntity<Void> create(@RequestBody JobPostCreateRequest request) {
        Long id = jobPostService.create(request);
        return ResponseEntity.created(URI.create("/api/job-posts/" + id)).build();
    }

    // 공고 상세
    @GetMapping("/{id}")
    public JobPostResponse get(@PathVariable Long id) {
        return jobPostService.get(id);
    }

    // 시군구 기준 공고 목록 — 구직자용, 모집 중(OPEN)만 (예: /api/job-posts?sigunguCode=29200)
    @GetMapping
    public List<JobPostResponse> list(@RequestParam String sigunguCode) {
        return jobPostService.listBySigungu(sigunguCode);
    }

    // 내 피드 — 구직자용, 관심구역 전체의 모집 중 공고 (F08)
    // employerId처럼 memberId도 인증(JWT) 도입 전 임시 파라미터.
    @GetMapping("/feed")
    public List<JobPostResponse> feed(@RequestParam Long memberId) {
        return jobPostService.listByMemberInterest(memberId);
    }

    // 내 공고 목록 — 구인자용, 모든 상태 포함 (F05)
    // 인증(F01) 전이라 employerId를 쿼리로 받는다. JWT 도입 시 파라미터만 빼고
    // 로그인 주체에서 꺼내도록 바꾸면 되며, 경로는 그대로라 클라이언트 수정이 없다.
    @GetMapping("/my")
    public List<JobPostResponse> listMine(@RequestParam Long employerId) {
        return jobPostService.listByEmployer(employerId);
    }

    // 공고 수정 — 전체 교체(보낸 값으로 전 필드를 덮어씀) → 204 No Content
    @PutMapping("/{id}")
    public ResponseEntity<Void> update(@PathVariable Long id,
                                       @RequestBody JobPostUpdateRequest request) {
        jobPostService.update(id, request);
        return ResponseEntity.noContent().build();
    }

    // 마감 API는 두지 않는다. 공고 등록 시 정한 모집 마감기한이 유일한 기준이고,
    // 도달하면 JobPostCloseScheduler가 자동으로 CLOSED로 전환한다.

    // 공고 취소 (F05) → 204 No Content
    // 행을 지우지 않고 상태만 CANCELED로 바꾼다. 마감된 공고도 근무 시작 전까지는 취소할 수 있다.
    // 이미 취소된 공고에 재요청해도 성공으로 처리한다(멱등).
    @PostMapping("/{id}/cancel")
    public ResponseEntity<Void> cancel(@PathVariable Long id) {
        jobPostService.cancel(id);
        return ResponseEntity.noContent().build();
    }
}
