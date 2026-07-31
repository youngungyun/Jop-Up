package com.ssafy.jobup.domain.district.dto;

import com.ssafy.jobup.domain.district.entity.District;

/** 시군구 한 건. 관심지역 선택 UI의 선택지이자, 관심지역 등록 요청에 그대로 쓰는 값. */
public record DistrictResponse(
        String sigunguCode,
        String sido,
        String sigungu
) {

    public static DistrictResponse from(District district) {
        return new DistrictResponse(
                district.getSigunguCode(),
                district.getSido(),
                district.getSigungu()
        );
    }
}
