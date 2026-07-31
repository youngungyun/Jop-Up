package com.ssafy.jobup.domain.district.controller;

import com.ssafy.jobup.domain.district.dto.DistrictResponse;
import com.ssafy.jobup.domain.district.service.DistrictService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 행정구역(시군구) 검색 API (F08).
 * 관심지역 등록 화면의 텍스트 검색이 여기를 조회한다 — 주소(건물) 검색이 아니라
 * 시군구 덩어리를 찾는 용도라 juso가 아닌 자체 district 테이블에서 찾는다.
 */
@RestController
@RequestMapping("/api/districts")
@RequiredArgsConstructor
public class DistrictController {

    private final DistrictService districtService;

    // 예: /api/districts (전체) 또는 /api/districts?keyword=광산 (검색)
    @GetMapping
    public List<DistrictResponse> search(@RequestParam(required = false) String keyword) {
        return districtService.search(keyword);
    }
}
