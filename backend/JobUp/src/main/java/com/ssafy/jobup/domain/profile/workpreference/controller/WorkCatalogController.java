package com.ssafy.jobup.domain.profile.workpreference.controller;

import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.service.WorkConditionCatalogService;
import com.ssafy.jobup.domain.profile.workpreference.service.WorkTimeCatalogService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Duration;
import java.util.List;

@Tag(name = "WorkCatalog", description = "근무 시간/근무 조건 목록 조회 API")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class WorkCatalogController {

    private static final Duration CATALOG_CACHE_DURATION = Duration.ofDays(1);

    private final WorkTimeCatalogService workTimeCatalogService;
    private final WorkConditionCatalogService workConditionCatalogService;

    @Operation(summary = "근무 시간 전체 목록 조회",
    description = "사용자와 무관한 전역 목록. 선호 여부는 포함하지 않는다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/work-time")
    public ResponseEntity<List<WorkTimeResponse>> getWorkTimeList() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(CATALOG_CACHE_DURATION).cachePublic())
                .body(workTimeCatalogService.getWorkTimeList());
    }

    @Operation(summary = "근무 조건 전체 목록 조회",
    description = "사용자와 무관한 전역 목록. 선호 여부는 포함하지 않는다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/work-condition")
    public ResponseEntity<List<WorkConditionResponse>> getWorkConditionList() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(CATALOG_CACHE_DURATION).cachePublic())
                .body(workConditionCatalogService.getWorkConditionList());
    }
}
