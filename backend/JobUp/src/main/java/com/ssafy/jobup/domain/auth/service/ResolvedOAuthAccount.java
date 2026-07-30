package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;

import java.util.Optional;

/**
 * provider 토큰 검증 결과.
 *
 * @param userInfo provider 가 알려준 사용자 정보
 * @param account  이미 가입된 계정. 아직 가입하지 않았으면 empty
 */
public record ResolvedOAuthAccount(ProviderUserInfo userInfo, Optional<OAuthAccount> account) {

    public boolean isSignedUp() {
        return account.isPresent();
    }

    public OAuthAccount requireAccount() throws MemberNotFoundException {
        return account.orElseThrow(MemberNotFoundException::new);
    }
}
