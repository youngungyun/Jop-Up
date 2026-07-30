package com.ssafy.jobup.domain.interestdistrict.dto;

/**
 * 관심 행정구역 등록 요청. 값들은 주소 검색 API(AddressResponse)가 준 것을 그대로 전달받는다.
 * memberId는 인증(JWT) 도입 전 임시 — 로그인 주체에서 꺼내도록 교체 예정.
 */
public record InterestDistrictCreateRequest(
        Long memberId,
        String sigunguCode,
        String sido,
        String sigungu
) {
}
