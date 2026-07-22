package com.ssafy.jobup.domain.jobpost.controller;

import com.ssafy.jobup.domain.jobpost.dto.JobPostCreateRequest;
import com.ssafy.jobup.domain.jobpost.dto.JobPostResponse;
import com.ssafy.jobup.domain.jobpost.dto.JobPostUpdateRequest;
import com.ssafy.jobup.domain.jobpost.service.JobPostService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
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

    // 시군구 기준 공고 목록 (예: /api/job-posts?sigunguCode=29200)
    @GetMapping
    public List<JobPostResponse> list(@RequestParam String sigunguCode) {
        return jobPostService.listBySigungu(sigunguCode);
    }

    // 공고 수정 — 전체 교체(보낸 값으로 전 필드를 덮어씀) → 204 No Content
    @PutMapping("/{id}")
    public ResponseEntity<Void> update(@PathVariable Long id,
                                       @RequestBody JobPostUpdateRequest request) {
        jobPostService.update(id, request);
        return ResponseEntity.noContent().build();
    }

    // 공고 취소(상태 전환) → 204 No Content
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> cancel(@PathVariable Long id) {
        jobPostService.cancel(id);
        return ResponseEntity.noContent().build();
    }
}
