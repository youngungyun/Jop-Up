package com.ssafy.jobup.domain.auth.oauth.extractor;


import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.UnsupportedProviderException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ProviderUserIdExtractorManagerTest {

    ProviderUserIdExtractorManager manager = new ProviderUserIdExtractorManager(
            List.of()
    );

    @Test
    @DisplayName("Provider에 맞는 Extractor가 없으면 UnsupportedProviderException 발생")
    void extract_unsupported_provider_exception() {
        assertThatThrownBy(() -> manager.extract(OAuthProvider.KAKAO, "token"))
                .isInstanceOf(UnsupportedProviderException.class);
    }
}