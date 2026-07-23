package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.UnsupportedProviderException;
import org.jspecify.annotations.NonNull;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class ProviderUserIdExtractManager {

    private final Map<OAuthProvider, ProviderUserIdExtractor> extractorMap;

    public ProviderUserIdExtractManager(List<ProviderUserIdExtractor> extractors) {
        this.extractorMap = extractors.stream()
                .collect(Collectors.toMap(
                        ProviderUserIdExtractor::getProvider,
                        extractor -> extractor
                ));
    }

    /**
     * Provider에 맞는 ProviderUserIdExtract에게 추출을 위임
     * @param provider OAuth 제공자
     * @param token 제공자로부터 받은 토큰
     * @return 토큰에서 추출한 provider_user_id
     */
    public String extract(@NonNull OAuthProvider provider, String token) {
        ProviderUserIdExtractor extractor = extractorMap.get(provider);
        if (extractor == null) {
            throw new UnsupportedProviderException(provider);
        }
        return extractor.extract(token);
    }
}
