package com.ssafy.jobup.domain.address.controller;

import com.ssafy.jobup.domain.address.dto.AddressResponse;
import com.ssafy.jobup.domain.address.service.AddressService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 주소 검색 API.
 * 공고 등록(F04)과 관심 지역 등록(F08) 양쪽에서 쓰므로 특정 도메인에 두지 않는다.
 */
@RestController
@RequestMapping("/api/addresses")
@RequiredArgsConstructor
public class AddressController {

    private final AddressService addressService;

    // 예: /api/addresses?keyword=하남산단6번로&page=1&size=10
    @GetMapping
    public List<AddressResponse> search(
            @RequestParam String keyword,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "10") int size) {
        return addressService.search(keyword, page, size);
    }
}
