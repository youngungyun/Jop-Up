package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import com.ssafy.jobup.domain.auth.oauth.exception.UnsupportedProviderException;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.NonNull;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
@Slf4j
public class ProviderTokenExtractorManager {

    private final Map<OAuthProvider, ProviderTokenExtractor> extractorMap;

    public ProviderTokenExtractorManager(List<ProviderTokenExtractor> extractors) {
        this.extractorMap = extractors.stream()
                .collect(Collectors.toMap(
                        ProviderTokenExtractor::getProvider,
                        extractor -> extractor
                ));
    }

    /**
     * Provider에 맞는 ProviderTokenExtractor에게 추출을 위임
     * @param provider OAuth 제공자
     * @param token 제공자로부터 받은 토큰
     * @return 토큰에서 추출한 provider_user_id와 email을 담은 {@link ProviderUserInfo}
     */
    public ProviderUserInfo extract(@NonNull OAuthProvider provider, @NonNull String token)
    throws OAuthException {
        ProviderTokenExtractor extractor = extractorMap.get(provider);
        if (extractor == null) {
            log.warn("Unsupported Provider: {}", provider);
            throw new UnsupportedProviderException(provider);
        }
        log.info("OAuth Provider: {}", provider);
        return extractor.extract(token);
    }
}
