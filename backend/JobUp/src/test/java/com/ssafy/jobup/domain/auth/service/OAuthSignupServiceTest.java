package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.dto.response.VerifyResponse;
import com.ssafy.jobup.domain.auth.exception.AlreadyExistsMemberException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenClaims;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static com.ssafy.jobup.domain.auth.service.AuthFixtures.EMAIL;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.PROVIDER;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.PROVIDER_USER_ID;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.TOKEN;
import static com.ssafy.jobup.domain.auth.service.AuthFixtures.verifyRequest;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class OAuthSignupServiceTest {

    @Mock
    private OAuthAccountResolver accountResolver;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private SignupTokenProvider signupTokenProvider;

    @Mock
    private AuthTokenIssuer authTokenIssuer;

    @Mock
    private WalletService walletService;

    @Mock
    private TrustScoreService trustScoreService;

    @InjectMocks
    private OAuthSignupService signupService;

    // ----- verify() -----

    @Test
    @DisplayName("verify - 계정이 없으면 signup token을 발급한다")
    void verify_newAccount_returnsSignupToken() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(notSignedUp());
        given(signupTokenProvider.issue(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER))
                .willReturn("signup-token");

        VerifyResponse response = signupService.verify(verifyRequest(MemberRole.WORKER));

        assertThat(response.signupToken()).isEqualTo("signup-token");
    }

    @Test
    @DisplayName("verify - 이미 같은 role로 가입된 계정이면 AlreadyExistsMemberException 발생")
    void verify_alreadyExistsWithSameRole_throwsException() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(signedUpAs(MemberRole.WORKER));

        assertThatThrownBy(() -> signupService.verify(verifyRequest(MemberRole.WORKER)))
                .isInstanceOf(AlreadyExistsMemberException.class);

        verify(signupTokenProvider, never()).issue(any(), any(), any(), any());
    }

    @Test
    @DisplayName("verify - 이미 다른 role로 가입된 계정이면 RoleMismatchException 발생")
    void verify_alreadyExistsWithDifferentRole_throwsException() {
        given(accountResolver.resolve(PROVIDER, TOKEN)).willReturn(signedUpAs(MemberRole.WORKER));

        assertThatThrownBy(() -> signupService.verify(verifyRequest(MemberRole.EMPLOYER)))
                .isInstanceOf(RoleMismatchException.class);

        verify(signupTokenProvider, never()).issue(any(), any(), any(), any());
    }

    // ----- signup() -----

    @Test
    @DisplayName("signup - 성공 시 회원을 생성하고 토큰을 반환한다")
    void signup_success_createsMemberAndReturnsTokens() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동");

        given(signupTokenProvider.verify("signup-token")).willReturn(
                new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER));
        given(memberRepository.save(any(Member.class))).willAnswer(invocation -> {
            Member member = invocation.getArgument(0);
            ReflectionTestUtils.setField(member, "id", 1L);
            return member;
        });
        given(authTokenIssuer.issueFor(any(Member.class)))
                .willReturn(new AuthTokens("access-token", "refresh-token"));

        SignupResponse response = signupService.signup(request);

        assertThat(response.tokens().accessToken()).isEqualTo("access-token");
        assertThat(response.tokens().refreshToken()).isEqualTo("refresh-token");
    }

    @Test
    @DisplayName("signup - 저장되는 Member에 OAuthAccount가 연결되어 cascade로 함께 저장된다")
    void signup_success_attachesOAuthAccountToMember() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동");

        given(signupTokenProvider.verify("signup-token")).willReturn(
                new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER));
        given(memberRepository.save(any(Member.class))).willAnswer(invocation -> {
            Member member = invocation.getArgument(0);
            // OAuthAccount 생성자의 양방향 연결이 실제로 일어났는지 저장 시점에 확인한다.
            assertThat(member.getOAuthAccount()).isNotNull();
            assertThat(member.getOAuthAccount().getProviderUserId()).isEqualTo(PROVIDER_USER_ID);
            assertThat(member.getOAuthAccount().getEmail()).isEqualTo(EMAIL);
            ReflectionTestUtils.setField(member, "id", 1L);
            return member;
        });
        given(authTokenIssuer.issueFor(any(Member.class)))
                .willReturn(new AuthTokens("access-token", "refresh-token"));

        signupService.signup(request);

        verify(memberRepository).save(any(Member.class));
    }

    @Test
    @DisplayName("signup - WORKER로 가입하면 지갑을 함께 생성한다")
    void signup_workerRole_createsWallet() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동");
        givenSignupSucceeds(MemberRole.WORKER);

        signupService.signup(request);

        ArgumentCaptor<Member> captor = ArgumentCaptor.forClass(Member.class);
        verify(walletService).createWallet(captor.capture());
        assertThat(captor.getValue().getId()).isEqualTo(1L);
        assertThat(captor.getValue().getRole()).isEqualTo(MemberRole.WORKER);
    }

    @Test
    @DisplayName("signup - EMPLOYER로 가입하면 지갑을 만들지 않는다")
    void signup_employerRole_doesNotCreateWallet() {
        var request = new SignupRequest("signup-token", MemberRole.EMPLOYER, "김사장");
        givenSignupSucceeds(MemberRole.EMPLOYER);

        signupService.signup(request);

        verify(walletService, never()).createWallet(any());
    }

    @Test
    @DisplayName("signup - WORKER로 가입하면 신뢰 점수를 함께 생성한다")
    void signup_workerRole_createsTrustScore() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동");
        givenSignupSucceeds(MemberRole.WORKER);

        signupService.signup(request);

        ArgumentCaptor<Member> captor = ArgumentCaptor.forClass(Member.class);
        verify(trustScoreService).createScore(captor.capture());
        assertThat(captor.getValue().getId()).isEqualTo(1L);
        assertThat(captor.getValue().getRole()).isEqualTo(MemberRole.WORKER);
    }

    @Test
    @DisplayName("signup - EMPLOYER로 가입하면 신뢰 점수를 만들지 않는다")
    void signup_employerRole_doesNotCreateTrustScore() {
        var request = new SignupRequest("signup-token", MemberRole.EMPLOYER, "김사장");
        givenSignupSucceeds(MemberRole.EMPLOYER);

        signupService.signup(request);

        verify(trustScoreService, never()).createScore(any());
    }

    private void givenSignupSucceeds(MemberRole role) {
        given(signupTokenProvider.verify("signup-token")).willReturn(
                new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, role));
        given(memberRepository.save(any(Member.class))).willAnswer(invocation -> {
            Member member = invocation.getArgument(0);
            ReflectionTestUtils.setField(member, "id", 1L);
            return member;
        });
        given(authTokenIssuer.issueFor(any(Member.class)))
                .willReturn(new AuthTokens("access-token", "refresh-token"));
    }

    @Test
    @DisplayName("signup - signup token의 role과 요청 role이 다르면 InvalidSignupTokenException 발생")
    void signup_roleMismatchWithSignupToken_throwsException() {
        var request = new SignupRequest("signup-token", MemberRole.EMPLOYER, "홍길동");

        given(signupTokenProvider.verify("signup-token")).willReturn(
                new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER));

        assertThatThrownBy(() -> signupService.signup(request))
                .isInstanceOf(InvalidSignupTokenException.class);

        verify(memberRepository, never()).save(any());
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
