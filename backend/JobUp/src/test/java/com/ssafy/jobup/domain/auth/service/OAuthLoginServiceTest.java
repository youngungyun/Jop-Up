package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.member.entity.Member;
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
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.loginRequest;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class OAuthLoginServiceTest {

    @Mock
    private OAuthAccountResolver accountResolver;

    @Mock
    private AuthTokenIssuer authTokenIssuer;

    @InjectMocks
    private OAuthLoginService loginService;

    @Test
    @DisplayName("잘못된 토큰이면 resolver에서 발생한 예외가 그대로 전파된다")
    void login_invalidToken_propagatesException() {
        given(accountResolver.resolve(PROVIDER, TOKEN))
                .willThrow(new InvalidTokenException(TOKEN));

        assertThatThrownBy(() -> loginService.login(loginRequest(MemberRole.WORKER)))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("존재하지 않는 회원이면 MemberNotFoundException 발생")
    void login_memberNotFound_throwsException() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(notSignedUp());

        assertThatThrownBy(() -> loginService.login(loginRequest(MemberRole.WORKER)))
                .isInstanceOf(MemberNotFoundException.class);

        verify(authTokenIssuer, never()).issueFor(any());
    }

    @Test
    @DisplayName("존재하는 회원이지만 요청한 role과 실제 role이 다르면 RoleMismatchException 발생")
    void login_roleMismatch_throwsException() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(signedUpAs(MemberRole.WORKER));

        assertThatThrownBy(() -> loginService.login(loginRequest(MemberRole.EMPLOYER)))
                .isInstanceOf(RoleMismatchException.class);

        verify(authTokenIssuer, never()).issueFor(any());
    }

    @Test
    @DisplayName("존재하는 회원이고 role이 일치하면 토큰을 발급한다")
    void login_success_returnsTokens() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(signedUpAs(MemberRole.WORKER));
        given(authTokenIssuer.issueFor(any(Member.class)))
                .willReturn(new AuthTokens("access-token", "refresh-token"));

        LoginResponse response = loginService.login(loginRequest(MemberRole.WORKER));

        assertThat(response.tokens().accessToken()).isEqualTo("access-token");
        assertThat(response.tokens().refreshToken()).isEqualTo("refresh-token");
    }

    private ResolvedOAuthAccount signedUpAs(MemberRole role) {
        return new ResolvedOAuthAccount(
                new ProviderUserInfo(PROVIDER_USER_ID, EMAIL),
                Optional.of(AuthFixtures.oAuthAccount(AuthFixtures.member(1L, role)))
        );
    }

    private ResolvedOAuthAccount notSignedUp() {
        return new ResolvedOAuthAccount(
                new ProviderUserInfo(PROVIDER_USER_ID, EMAIL), Optional.empty());
    }
}
