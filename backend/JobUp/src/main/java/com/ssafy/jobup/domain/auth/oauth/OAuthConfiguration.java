package com.ssafy.jobup.domain.auth.oauth;

import com.ssafy.jobup.domain.auth.jwt.RefreshTokenHasher;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtDecoders;
import org.springframework.web.client.RestClient;

@Configuration
public class OAuthConfiguration {

    @Bean
    JwtDecoder jwtDecoder(@Value("${kakao.jwks-uri}") String jwksUri) {
        return JwtDecoders.fromIssuerLocation(jwksUri);
    }

    @Bean
    RestClient naverUserInfoRestClient(
            @Value("${naver.userInfo.endpoint}") String uri
    ) {
        return RestClient.builder()
                .baseUrl(uri)
                .build();
    }
}
