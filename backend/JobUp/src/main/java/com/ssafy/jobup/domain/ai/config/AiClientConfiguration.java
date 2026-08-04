package com.ssafy.jobup.domain.ai.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

import java.time.Duration;

@Configuration
public class AiClientConfiguration {

    /**
     * FastAPI는 OCR·STT 처리 시간이 일반 API보다 길 수 있다.
     * 연결 실패는 빨리 감지하고, 실제 추론 응답은 설정값만큼 기다린다.
     */
    @Bean
    RestClient aiRestClient(
            @Value("${ai.api-url}") String apiUrl,
            @Value("${ai.read-timeout-seconds:90}") long readTimeoutSeconds) {
        SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
        requestFactory.setConnectTimeout(Duration.ofSeconds(3));
        requestFactory.setReadTimeout(Duration.ofSeconds(readTimeoutSeconds));

        return RestClient.builder()
                .baseUrl(apiUrl)
                .requestFactory(requestFactory)
                .build();
    }
}
