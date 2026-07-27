package com.ssafy.jobup.domain.auth.oauth.exception;

import com.ssafy.jobup.domain.auth.TokenPrefixer;

public class ProviderException extends OAuthException {
    public ProviderException(String token) {
        super("유저 정보를 가져오는데 실패했습니다. %s".formatted(
                TokenPrefixer.maskPrefix(token)
        ));
    }
}
