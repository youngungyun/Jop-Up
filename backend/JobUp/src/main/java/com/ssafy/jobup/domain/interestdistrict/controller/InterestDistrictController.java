package com.ssafy.jobup.domain.interestdistrict.controller;

import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictCreateRequest;
import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictResponse;
import com.ssafy.jobup.domain.interestdistrict.service.InterestDistrictService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 관심 행정구역 API (F08).
 * memberId 파라미터는 인증(JWT) 도입 전 임시 — 로그인 주체에서 꺼내도록 교체 예정.
 */
@RestController
@RequestMapping("/api/interest-districts")
@RequiredArgsConstructor
public class InterestDistrictController {

    private final InterestDistrictService interestDistrictService;

    // 예: /api/interest-districts?memberId=1
    @GetMapping
    public List<InterestDistrictResponse> getAll(@RequestParam Long memberId) {
        return interestDistrictService.getAll(memberId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public InterestDistrictResponse register(@RequestBody InterestDistrictCreateRequest request) {
        return interestDistrictService.register(request);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void remove(@PathVariable Long id) {
        interestDistrictService.remove(id);
    }
}
