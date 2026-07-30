package com.ssafy.jobup.domain.address.dto;


/**
 * 주소 검색 결과 한 건. 공고 등록(F04)·관심 지역 등록(F08)에서 사용한다.

 * 클라이언트는 사용자가 고른 항목을 통째로 보관했다가 공고 등록 시 그대로 전송한다.
 * 주소 문자열만 들고 있으면 코드가 사라져 지역 기반 탐색을 할 수 없다.
 */
public record AddressResponse(
        String roadAddress,   // 도로명 전체주소 — job_post.address_base
        String jibunAddress,  // 지번주소 — 표시용
        String zipCode,       // 우편번호
        String bcode,         // 법정동코드 10자리
        String sigunguCode,   // 시군구코드 5자리 — 공고 탐색 기준
        String sido,          // 시도명
        String sigungu,       // 시군구명
        String eupmyeondong   // 읍면동명
) {

    /** 법정동코드 자릿수. 건물관리번호(25자리) 앞부분에서 이만큼 잘라 쓴다. */
    private static final int BCODE_LENGTH = 10;

    /** 시군구코드 자릿수. 법정동코드 앞 5자리(시도 2 + 시군구 3). */
    private static final int SIGUNGU_CODE_LENGTH = 5;

    public static AddressResponse from(JusoApiResponse.Juso juso) {
        String bcode = extractBcode(juso.bdMgtSn());
        return new AddressResponse(
                juso.roadAddr(),
                juso.jibunAddr(),
                juso.zipNo(),
                bcode,
                extractSigunguCode(bcode),
                juso.siNm(),
                juso.sggNm(),
                juso.emdNm()
        );
    }

    private static String extractBcode(String bdMgtSn) {
        if (bdMgtSn == null || bdMgtSn.length() < BCODE_LENGTH) {
            return null;
        }
        return bdMgtSn.substring(0, BCODE_LENGTH);
    }

    private static String extractSigunguCode(String bcode) {
        if (bcode == null) {
            return null;
        }
        return bcode.substring(0, SIGUNGU_CODE_LENGTH);
    }
}
