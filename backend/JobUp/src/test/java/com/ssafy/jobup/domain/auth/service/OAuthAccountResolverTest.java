package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static com.ssafy.jobup.domain.auth.service.AuthFixtures.EMAIL;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.PROVIDER;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.PROVIDER_USER_ID;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.TOKEN;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class OAuthAccountResolverTest {

    @Mock
    private ProviderTokenExtractorManager extractorManager;

    @Mock
    private OAuthAccountRepository accountRepository;

    @InjectMocks
    private OAuthAccountResolver resolver;

    @Test
    @DisplayName("가입된 계정이 있으면 계정과 provider 사용자 정보를 함께 돌려준다")
    void resolve_signedUpAccount_returnsAccount() {
        OAuthAccount account = AuthFixtures.oAuthAccount(AuthFixtures.member(1L, MemberRole.WORKER));
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(accountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.of(account));

        ResolvedOAuthAccount resolved = resolver.resolve(PROVIDER, TOKEN);

        assertThat(resolved.isSignedUp()).isTrue();
        assertThat(resolved.requireAccount()).isSameAs(account);
        assertThat(resolved.userInfo().email()).isEqualTo(EMAIL);
    }

    @Test
    @DisplayName("가입된 계정이 없으면 empty 를 담아 돌려주고, requireAccount는 예외를 던진다")
    void resolve_notSignedUp_returnsEmpty() {
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(accountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.empty());

        ResolvedOAuthAccount resolved = resolver.resolve(PROVIDER, TOKEN);

        assertThat(resolved.isSignedUp()).isFalse();
        assertThat(resolved.userInfo().providerUserId()).isEqualTo(PROVIDER_USER_ID);
        assertThatThrownBy(resolved::requireAccount).isInstanceOf(MemberNotFoundException.class);
    }

    @Test
    @DisplayName("provider 토큰이 잘못되면 extractor에서 발생한 예외가 그대로 전파된다")
    void resolve_invalidProviderToken_propagatesException() {
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willThrow(new InvalidTokenException(TOKEN));

        assertThatThrownBy(() -> resolver.resolve(PROVIDER, TOKEN))
                .isInstanceOf(InvalidTokenException.class);
    }
}
