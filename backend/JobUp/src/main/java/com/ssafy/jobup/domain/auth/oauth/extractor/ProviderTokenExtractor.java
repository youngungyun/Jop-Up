package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;

public interface ProviderTokenExtractor {

    /**
     * 해당 Extractor가 지원하는 Provider 타입을 리턴함
     * @return
     */
    OAuthProvider getProvider();

    /**
     * 토큰을 받아 provider_user_id와 email 추출
     * @param token 추출할 토큰
     * @return 추출된 provider_user_id와 email을 담은 {@link ProviderUserInfo}
     */
    ProviderUserInfo extract(String token);
}
