package com.ssafy.jobup.domain.auth.oauth.exception;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;

public class UnsupportedProviderException extends OAuthException {

    public UnsupportedProviderException(OAuthProvider provider) {
        super("지원하지 않는 Provider입니다: %s".formatted(provider));
    }
}
