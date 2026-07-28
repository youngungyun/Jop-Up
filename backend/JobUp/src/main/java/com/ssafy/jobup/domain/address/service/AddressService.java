package com.ssafy.jobup.domain.address.service;

import com.ssafy.jobup.domain.address.dto.AddressResponse;
import com.ssafy.jobup.domain.address.dto.JusoApiResponse;
import com.ssafy.jobup.domain.address.exception.AddressSearchFailedException;
import com.ssafy.jobup.domain.address.exception.InvalidAddressKeywordException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;
import java.util.Set;

/**
 * 주소 검색 (F04 공고 등록, F08 관심 지역 등록).
 * <p>
 * 도로명주소 API(juso.go.kr)를 호출해 우리 스키마에 맞는 형태로 정제한다.
 * 승인키는 서버에만 둔다 — 앱에 넣으면 APK를 열어 꺼낼 수 있다.
 */
@Slf4j
@Service
public class AddressService {

    /** juso 결과 페이지 번호(1-기반). 페이지 넘김 UX를 쓰지 않으므로 첫 페이지 고정. */
    private static final int PAGE = 1;

    /** 한 번에 받는 주소 개수. 모바일 한 화면에 들어오게 5개 — 부족하면 키워드를 좁히는 UX 전제. */
    private static final int SIZE = 5;

    /** 검색어 최소 길이. juso가 2자 미만을 거부하므로 외부 호출 전에 거른다. */
    private static final int MIN_KEYWORD_LENGTH = 2;

    /**
     * "검색어가 문제"라는 뜻의 juso errorCode — 사용자가 고칠 수 있으므로 400으로 분류한다.
     * (E0005 검색어 없음 / E0006 상세히 입력 / E0008 글자 수 부족 / E0009 문자+숫자 같이 /
     *  E0010 너무 긺 / E0012 특수문자+숫자만 불가 / E0013 SQL 예약어·특수문자 불가)
     * 목록에 없는 코드(승인키·시스템 오류 등)는 juso 쪽 문제로 보고 502로 처리한다.
     */
    private static final Set<String> KEYWORD_ERROR_CODES =
            Set.of("E0005", "E0006", "E0008", "E0009", "E0010", "E0012", "E0013");

    private final RestClient restClient;
    private final String confmKey;

    public AddressService(
            @Qualifier("jusoRestClient") RestClient restClient,
            @Value("${juso.confm-key}") String confmKey) {
        this.restClient = restClient;
        this.confmKey = confmKey;
    }

    public List<AddressResponse> search(String keyword) {
        String trimmed = (keyword == null) ? "" : keyword.strip();
        if (trimmed.length() < MIN_KEYWORD_LENGTH) {
            throw new InvalidAddressKeywordException();
        }

        JusoApiResponse response;
        try {
            response = restClient.get()
                    .uri(uriBuilder -> uriBuilder
                            .queryParam("confmKey", confmKey)
                            .queryParam("keyword", trimmed)
                            .queryParam("currentPage", PAGE)
                            .queryParam("countPerPage", SIZE)
                            .queryParam("resultType", "json")
                            .build())
                    .retrieve()
                    .body(JusoApiResponse.class);
        } catch (RestClientException e) {
            // 타임아웃, 연결 실패, JSON이 아닌 응답(점검 페이지 등)
            log.warn("주소 API 호출 실패", e);
            throw new AddressSearchFailedException("주소 API를 호출할 수 없습니다.");
        }

        // 호출은 됐지만 약속된 모양(results.common)이 아닌 응답 — 빈 본문, 구조 변경 등
        if (response == null || response.results() == null || response.results().common() == null) {
            log.warn("주소 API 비정상 응답: results 또는 common 누락");
            throw new AddressSearchFailedException("주소 API가 비정상 응답을 반환했습니다.");
        }

        // 이 API는 실패해도 HTTP 200을 주고 본문 errorCode로 성패를 알린다.
        JusoApiResponse.Common common = response.results().common();
        if (!"0".equals(common.errorCode())) {
            log.warn("주소 검색 실패: code={}, message={}", common.errorCode(), common.errorMessage());
            if (KEYWORD_ERROR_CODES.contains(common.errorCode())) {
                throw new InvalidAddressKeywordException(common.errorMessage());
            }
            throw new AddressSearchFailedException(common.errorMessage());
        }

        List<JusoApiResponse.Juso> jusoList = response.results().juso();
        if (jusoList == null) {
            log.warn("주소 API 비정상 응답: errorCode는 정상이나 juso 목록 누락");
            throw new AddressSearchFailedException("주소 API가 비정상 응답을 반환했습니다.");
        }

        // 법정동코드를 못 뽑은 항목은 선택지에서 제외 — 골라도 공고 등록(bcode NOT NULL)이 불가능하다.
        return jusoList.stream()
                .map(AddressResponse::from)
                .filter(address -> address.bcode() != null)
                .toList();
    }
}
