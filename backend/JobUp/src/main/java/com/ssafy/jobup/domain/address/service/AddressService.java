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

import java.util.List;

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

        JusoApiResponse response = restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .queryParam("confmKey", confmKey)
                        .queryParam("keyword", trimmed)
                        .queryParam("currentPage", PAGE)
                        .queryParam("countPerPage", SIZE)
                        .queryParam("resultType", "json")
                        .build())
                .retrieve()
                .body(JusoApiResponse.class);

        // 이 API는 실패해도 HTTP 200을 주고 본문 errorCode로 성패를 알린다.
        JusoApiResponse.Common common = response.results().common();
        if (!"0".equals(common.errorCode())) {
            log.warn("주소 검색 실패: code={}, message={}", common.errorCode(), common.errorMessage());
            throw new AddressSearchFailedException(common.errorMessage());
        }

        return response.results().juso().stream()
                .map(AddressResponse::from)
                .toList();
    }
}
