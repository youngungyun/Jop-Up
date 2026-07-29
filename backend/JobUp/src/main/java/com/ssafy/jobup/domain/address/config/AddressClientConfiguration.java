package com.ssafy.jobup.domain.address.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

import java.time.Duration;

@Configuration
public class AddressClientConfiguration {

    /**
     * 타임아웃을 반드시 건다. 외부 API가 응답하지 않으면 우리 서버의 요청 스레드가
     * 계속 묶여, 주소 검색과 무관한 다른 요청까지 느려진다.
     */
    @Bean
    RestClient jusoRestClient(@Value("${juso.endpoint}") String endpoint) {
        SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
        requestFactory.setConnectTimeout(Duration.ofSeconds(3));
        requestFactory.setReadTimeout(Duration.ofSeconds(5));

        return RestClient.builder()
                .baseUrl(endpoint)
                .requestFactory(requestFactory)
                .build();
    }
}
