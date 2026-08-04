package com.ssafy.jobup.domain.jobpost.controller;

import com.ssafy.jobup.domain.jobpost.dto.JobPostCreateRequest;
import com.ssafy.jobup.domain.jobpost.dto.JobPostResponse;
import com.ssafy.jobup.domain.jobpost.dto.JobPostUpdateRequest;
import com.ssafy.jobup.domain.jobpost.service.JobPostService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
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
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

/**
 * 공고 REST API.
 * 구인자: 생성/수정/취소 (F04~F07)  |  구직자: 목록/상세 조회 (F09, F11)
 */
@RestController
@RequestMapping("/api/job-posts")
@RequiredArgsConstructor
@Tag(name = "공고", description = "구인 공고 등록·조회·수정·취소 API")
public class JobPostController {
    private final JobPostService jobPostService;

    // 공고 생성 → 201 Created + Location 헤더
    @Operation(
            summary = "[구인자] 공고 등록",
            description = "구인 공고를 등록합니다. 등록 직후 공고는 OPEN 상태이며 확정 인원은 0명입니다. "
                    + "현재 employerId는 요청 본문으로 받으며, JWT 연동 후 로그인 사용자 정보로 대체됩니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공. Location 헤더에 생성된 공고 주소를 반환"),
            @ApiResponse(responseCode = "400", description = "요청 본문 형식이 올바르지 않음")
    })
    @PostMapping
    public ResponseEntity<Void> create(@RequestBody JobPostCreateRequest request) {
        Long id = jobPostService.create(request);
        return ResponseEntity.created(URI.create("/api/job-posts/" + id)).build();
    }

    // 공고 상세
    @Operation(summary = "[구직자] 공고 상세 조회", description = "공고의 근무 조건, 모집 현황, 상태를 조회합니다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 공고 ID")
    })
    @GetMapping("/{id}")
    public JobPostResponse get(
            @Parameter(description = "조회할 공고 ID", example = "1") @PathVariable Long id) {
        return jobPostService.get(id);
    }

    // 시군구 기준 공고 목록 — 구직자용, 모집 중(OPEN)만 (예: /api/job-posts?sigunguCode=29200)
    @Operation(
            summary = "[구직자] 시군구별 모집 공고 목록 조회",
            description = "구직자용 목록입니다. 지정한 시군구의 OPEN 공고 중 모집 마감일이 지나지 않은 공고만 "
                    + "근무 시작일이 빠른 순서로 반환합니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "400", description = "sigunguCode 누락 또는 형식 오류")
    })
    @GetMapping
    public List<JobPostResponse> list(
            @Parameter(description = "시군구 코드 5자리", example = "29200") @RequestParam(name = "sigunguCode") String sigunguCode) {
        return jobPostService.listBySigungu(sigunguCode);
    }

    // 내 피드 — 구직자용, 관심구역 전체의 모집 중 공고 (F08)
    // employerId처럼 memberId도 인증(JWT) 도입 전 임시 파라미터.
    @Operation(
            summary = "[구직자] 관심 지역 공고 피드 조회",
            description = "관심 지역의 모집 중 공고를 조건으로 검색합니다. 근무 가능 기간과 시간대는 공고의 "
                    + "근무 기간 및 일일 근무 시간대가 겹치는 경우에만 반환합니다. "
                    + "workStartTo는 종료일 다음 날 00:00:00처럼 제외 범위로 전달합니다."
    )
    @GetMapping("/feed")
    public List<JobPostResponse> feed(
            @RequestParam(name = "memberId") Long memberId,
            @Parameter(description = "선택한 시군구 코드. 생략하면 회원의 관심 지역 전체를 조회", example = "29200")
            @RequestParam(name = "sigunguCode", required = false) String sigunguCode,
            @RequestParam(name = "keyword", required = false) String keyword,
            @RequestParam(name = "workConditionIds", required = false) List<Long> workConditionIds,
            @RequestParam(name = "certificationIds", required = false) List<Long> certificationIds,
            @RequestParam(name = "workStartFrom", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime workStartFrom,
            @RequestParam(name = "workStartTo", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime workStartTo,
            @RequestParam(name = "workStartTimeFrom", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.TIME) LocalTime workStartTimeFrom,
            @RequestParam(name = "workStartTimeTo", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.TIME) LocalTime workStartTimeTo
    ) {
        return jobPostService.searchByMemberInterest(
                memberId, sigunguCode, keyword, workConditionIds, certificationIds,
                workStartFrom, workStartTo, workStartTimeFrom, workStartTimeTo);
    }

    // 내 공고 목록 — 구인자용, 모든 상태 포함 (F05)
    // 인증(F01) 전이라 employerId를 쿼리로 받는다. JWT 도입 시 파라미터만 빼고
    // 로그인 주체에서 꺼내도록 바꾸면 되며, 경로는 그대로라 클라이언트 수정이 없다.
    @Operation(
            summary = "[구인자] 내 공고 목록 조회",
            description = "구인자가 등록한 공고를 최신 등록순으로 반환합니다. 모집 중, 마감, 취소 공고를 모두 포함합니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "400", description = "employerId 누락 또는 형식 오류")
    })
    @GetMapping("/my")
    public List<JobPostResponse> listMine(
            @Parameter(description = "구인자 회원 ID", example = "1") @RequestParam(name = "employerId") Long employerId) {
        return jobPostService.listByEmployer(employerId);
    }

    // 공고 수정 — 전체 교체(보낸 값으로 전 필드를 덮어씀) → 204 No Content
    @Operation(
            summary = "[구인자] 공고 수정",
            description = "공고 정보를 전체 교체합니다. 작성자, 확정 인원, 공고 상태는 수정할 수 없습니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "204", description = "수정 성공"),
            @ApiResponse(responseCode = "400", description = "요청 본문 형식이 올바르지 않음"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 공고 ID")
    })
    @PutMapping("/{id}")
    public ResponseEntity<Void> update(@Parameter(description = "수정할 공고 ID", example = "1") @PathVariable Long id,
                                       @RequestBody JobPostUpdateRequest request) {
        jobPostService.update(id, request);
        return ResponseEntity.noContent().build();
    }

    // 마감 API는 두지 않는다. 공고 등록 시 정한 모집 마감기한이 유일한 기준이고,
    // 도달하면 JobPostCloseScheduler가 자동으로 CLOSED로 전환한다.

    // 공고 취소 (F05) → 204 No Content
    // 행을 지우지 않고 상태만 CANCELED로 바꾼다. 마감된 공고도 근무 시작 전까지는 취소할 수 있다.
    // 이미 취소된 공고에 재요청해도 성공으로 처리한다(멱등).
    @Operation(
            summary = "공고 취소",
            description = "공고를 삭제하지 않고 CANCELED 상태로 전환합니다. 이미 취소된 공고는 성공으로 처리하며, "
                    + "근무 시작 시각 이후에는 취소할 수 없습니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "204", description = "취소 성공 또는 이미 취소된 공고"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 공고 ID"),
            @ApiResponse(responseCode = "409", description = "근무가 시작되어 취소할 수 없음")
    })
    @PostMapping("/{id}/cancel")
    public ResponseEntity<Void> cancel(
            @Parameter(description = "취소할 공고 ID", example = "1") @PathVariable Long id) {
        jobPostService.cancel(id);
        return ResponseEntity.noContent().build();
    }
}
