package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Optional;

/**
 * provider 토큰에서 사용자 정보를 뽑아 우리 쪽 OAuth 계정을 찾는다.
 * <p>
 * 로그인과 회원가입 검증이 똑같이 필요한 단계라서 한 곳으로 모았다.
 */
@Component
@RequiredArgsConstructor
public class OAuthAccountResolver {

    private final ProviderTokenExtractorManager extractorManager;
    private final OAuthAccountRepository accountRepository;

    /**
     * @return provider 가 알려준 사용자 정보와, 이미 가입된 계정(없으면 empty)
     */
    public ResolvedOAuthAccount resolve(OAuthProvider provider, String token) {
        ProviderUserInfo userInfo = extractorManager.extract(provider, token);
        Optional<OAuthAccount> account =
                accountRepository.findByProviderAndProviderUserId(provider, userInfo.providerUserId());

        return new ResolvedOAuthAccount(userInfo, account);
    }
}
