package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InternalProviderException;
import lombok.RequiredArgsConstructor;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/**
 * Naver 담당
 * access token으로 Naver 엔드포인트에 요청하여 provider_user_id와 email 추출
 */
@Component
@RequiredArgsConstructor
public class NaverProviderTokenExtractor implements ProviderTokenExtractor {

    private static final String SUCCESS_RESULT_CODE = "00";

    @Qualifier(value = "naverUserInfoRestClient")
    private final RestClient restClient;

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

        validate(profile);
        return new ProviderUserInfo(profile.response().id(), profile.response().email());
    }

    private void validate(NaverProfileResponse profile) {
        if (profile == null
                || !SUCCESS_RESULT_CODE.equals(profile.resultCode())
                || profile.response() == null
                || profile.response().id() == null) {
            throw new InternalProviderException(String.valueOf(profile));
        }
    }

    private record NaverProfileResponse(String resultCode, String message, NaverProfile response) {}

    private record NaverProfile(String id, String email) {}
}
