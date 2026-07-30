package com.ssafy.jobup.domain.interestdistrict.dto;

import com.ssafy.jobup.domain.interestdistrict.entity.InterestDistrict;

/** 관심 행정구역 한 건. 목록 표시와 삭제(id 필요)에 쓴다. */
public record InterestDistrictResponse(
        Long id,
        String sigunguCode,
        String sido,
        String sigungu
) {

    public static InterestDistrictResponse from(InterestDistrict district) {
        return new InterestDistrictResponse(
                district.getId(),
                district.getSigunguCode(),
                district.getSido(),
                district.getSigungu()
        );
    }
}
