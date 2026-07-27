package com.ssafy.jobup.domain.address.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

/**
 * 도로명주소 검색 API(juso.go.kr)의 원본 응답.
 * 응답에는 25개 필드가 오지만 우리가 쓰는 것만 선언한다.
 * 나머지는 {@code @JsonIgnoreProperties}로 무시한다 — 제공처가 필드를 추가해도 깨지지 않는다.
 * 주의: 이 API는 실패해도 HTTP 200을 주고 본문의 errorCode로 성패를 알린다.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record JusoApiResponse(Results results) {

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Results(Common common, List<Juso> juso) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Common(
            String errorCode,     // "0"이면 정상
            String errorMessage,
            String totalCount     // 숫자지만 문자열로 온다
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Juso(
            String roadAddr,   // 도로명 전체주소
            String jibunAddr,  // 지번주소
            String zipNo,      // 우편번호
            String siNm,       // 시도명
            String sggNm,      // 시군구명
            String emdNm,      // 읍면동명

            /**
             * 건물관리번호 25자리. 앞 10자리가 법정동코드다.
             * admCd(행정동코드)와 혼동하지 말 것 — 우리는 법정동코드를 쓴다.
             */
            String bdMgtSn
    ) {
    }
}
