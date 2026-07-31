package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.ssafy.jobup.global.util.TokenPrefixer;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InternalProviderException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/**
 * Naver 담당
 * access token으로 Naver 엔드포인트에 요청하여 provider_user_id와 email 추출
 */
@Component
@Slf4j
public class NaverProviderTokenExtractor implements ProviderTokenExtractor {

    private static final String SUCCESS_RESULT_CODE = "00";

    private final RestClient restClient;

    public NaverProviderTokenExtractor(
            @Qualifier(value = "naverUserInfoRestClient")
            RestClient restClient) {
        this.restClient = restClient;
    }

    @Override
    public OAuthProvider getProvider() {
        return OAuthProvider.NAVER;
    }

    @Override
    public ProviderUserInfo extract(@NonNull String token) {
        var profile = restClient.get().header("Authorization",
                "Bearer %s".formatted(token))
                .retrieve()
                .body(NaverProfileResponse.class);

        validate(profile, token);
        return new ProviderUserInfo(profile.response().id(), profile.response().email());
    }

    /**
     * Naver 응답 검증.
     * profile 자체가 없거나 성공인데도 응답 형태가 이상하면 provider 쪽 문제로 보고 InternalProviderException을,
     * resultCode가 실패면 토큰 자체가 유효하지 않다는 뜻이라 InvalidTokenException을 던진다.
     */
    private void validate(NaverProfileResponse profile, String token) throws
            InvalidTokenException, InternalProviderException
    {
        if (profile == null) {
            log.error("Naver profile is null. token prefix = {}", TokenPrefixer.maskPrefix(token));
            throw new InternalProviderException(token);
        }
        if (!SUCCESS_RESULT_CODE.equals(profile.resultCode())) {
            throw new InvalidTokenException(token);
        }
        if (profile.response() == null || profile.response().id() == null) {
            log.error("Naver profile response is null. token prefix = {}", TokenPrefixer.maskPrefix(token));
            throw new InternalProviderException(String.valueOf(profile));
        }
    }

    private record NaverProfileResponse(
            @JsonProperty("resultcode") String resultCode,
            String message,
            NaverProfile response
    ) {}

    private record NaverProfile(String id, String email) {}
}
