package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.LogoutRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.request.VerifyRequest;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.dto.response.VerifyResponse;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.exception.AlreadyExistsMemberException;
import com.ssafy.jobup.domain.auth.exception.DuplicatePhoneException;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenHasher;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenInfo;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenClaims;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.MemberRefreshTokenRepository;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;
import java.util.Optional;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    private static final OAuthProvider PROVIDER = OAuthProvider.KAKAO;
    private static final String PROVIDER_USER_ID = "provider_user_id";
    private static final String TOKEN = "token";
    private static final String EMAIL = "test@example.com";

    @Mock
    private JwtProvider jwtProvider;

    @Mock
    private ProviderTokenExtractorManager extractorManager;

    @Mock
    private OAuthAccountRepository oAuthAccountRepository;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private MemberRefreshTokenRepository refreshTokenRepository;

    @Mock
    private RefreshTokenHasher hasher;

    @InjectMocks
    private AuthService authService;

    // ----- login() -----

    @Test
    @DisplayName("login - 잘못된 토큰이면 extractor에서 발생한 예외가 그대로 전파된다")
    void login_invalidToken_propagatesException() {
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willThrow(new InvalidTokenException(TOKEN));

        assertThatThrownBy(() -> authService.login(loginRequest(MemberRole.WORKER)))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("login - 존재하지 않는 회원이면 MemberNotFoundException 발생")
    void login_memberNotFound_throwsException() {
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> authService.login(loginRequest(MemberRole.WORKER)))
                .isInstanceOf(MemberNotFoundException.class);
    }

    @Test
    @DisplayName("login - 존재하는 회원이지만 요청한 role과 실제 role이 다르면 RoleMismatchException 발생")
    void login_roleMismatch_throwsException() {
        Member member = createMember(1L, MemberRole.WORKER);
        OAuthAccount oAuthAccount = createOAuthAccount(member, PROVIDER, PROVIDER_USER_ID, EMAIL);

        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.of(oAuthAccount));

        assertThatThrownBy(() -> authService.login(loginRequest(MemberRole.EMPLOYER)))
                .isInstanceOf(RoleMismatchException.class);

        verify(jwtProvider, never()).createAccessToken(anyLong(), any());
    }

    @Test
    @DisplayName("login - 존재하는 회원이고 role이 일치하면 토큰을 발급하고 refresh token을 저장한다")
    void login_success_returnsTokensAndPersistsRefreshToken() {
        Member member = createMember(1L, MemberRole.WORKER);
        OAuthAccount oAuthAccount = createOAuthAccount(member, PROVIDER, PROVIDER_USER_ID, EMAIL);

        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.of(oAuthAccount));
        given(jwtProvider.createAccessToken(1L, MemberRole.WORKER)).willReturn("access-token");
        given(jwtProvider.createRefreshToken(1L))
                .willReturn(new RefreshTokenInfo("refresh-token", Instant.now(), Instant.now().plusSeconds(3600)));
        given(hasher.hash("refresh-token")).willReturn("hashed-refresh-token");

        LoginResponse response = authService.login(loginRequest(MemberRole.WORKER));

        assertThat(response.tokens().accessToken()).isEqualTo("access-token");
        assertThat(response.tokens().refreshToken()).isEqualTo("refresh-token");
        verify(refreshTokenRepository).save(any(MemberRefreshToken.class));
    }

    // ----- verify() -----

    @Test
    @DisplayName("verify - 계정이 없으면 signup token을 발급한다")
    void verify_newAccount_returnsSignupToken() {
        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.empty());
        given(jwtProvider.createSignupToken(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER))
                .willReturn("signup-token");

        VerifyResponse response = authService.verify(verifyRequest(MemberRole.WORKER));

        assertThat(response.signupToken()).isEqualTo("signup-token");
    }

    @Test
    @DisplayName("verify - 이미 같은 role로 가입된 계정이면 AlreadyExistsMemberException 발생")
    void verify_alreadyExistsWithSameRole_throwsException() {
        Member member = createMember(1L, MemberRole.WORKER);
        OAuthAccount oAuthAccount = createOAuthAccount(member, PROVIDER, PROVIDER_USER_ID, EMAIL);

        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.of(oAuthAccount));

        assertThatThrownBy(() -> authService.verify(verifyRequest(MemberRole.WORKER)))
                .isInstanceOf(AlreadyExistsMemberException.class);

        verify(jwtProvider, never()).createSignupToken(any(), any(), any(), any());
    }

    @Test
    @DisplayName("verify - 이미 다른 role로 가입된 계정이면 RoleMismatchException 발생")
    void verify_alreadyExistsWithDifferentRole_throwsException() {
        Member member = createMember(1L, MemberRole.WORKER);
        OAuthAccount oAuthAccount = createOAuthAccount(member, PROVIDER, PROVIDER_USER_ID, EMAIL);

        given(extractorManager.extract(PROVIDER, TOKEN))
                .willReturn(new ProviderUserInfo(PROVIDER_USER_ID, EMAIL));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(PROVIDER, PROVIDER_USER_ID))
                .willReturn(Optional.of(oAuthAccount));

        assertThatThrownBy(() -> authService.verify(verifyRequest(MemberRole.EMPLOYER)))
                .isInstanceOf(RoleMismatchException.class);

        verify(jwtProvider, never()).createSignupToken(any(), any(), any(), any());
    }

    // ----- signup() -----

    @Test
    @DisplayName("signup - 성공 시 회원을 생성하고 refresh token을 저장한 뒤 토큰을 반환한다")
    void signup_success_createsMemberAndReturnsTokens() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동", "010-1234-5678");
        var claims = new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);

        given(memberRepository.existsByPhone("010-1234-5678")).willReturn(false);
        given(jwtProvider.validateSignupToken("signup-token")).willReturn(claims);
        given(memberRepository.save(any(Member.class))).willAnswer(invocation -> {
            Member member = invocation.getArgument(0);
            ReflectionTestUtils.setField(member, "id", 1L);
            return member;
        });
        given(jwtProvider.createAccessToken(1L, MemberRole.WORKER)).willReturn("access-token");
        given(jwtProvider.createRefreshToken(1L))
                .willReturn(new RefreshTokenInfo("refresh-token", Instant.now(), Instant.now().plusSeconds(3600)));
        given(hasher.hash("refresh-token")).willReturn("hashed-refresh-token");

        SignupResponse response = authService.signup(request);

        assertThat(response.tokens().accessToken()).isEqualTo("access-token");
        assertThat(response.tokens().refreshToken()).isEqualTo("refresh-token");
        verify(refreshTokenRepository).save(any(MemberRefreshToken.class));
    }

    @Test
    @DisplayName("signup - 이미 가입된 전화번호면 DuplicatePhoneException 발생하고 이후 처리는 건너뛴다")
    void signup_duplicatePhone_throwsExceptionAndSkipsRest() {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동", "010-1234-5678");
        given(memberRepository.existsByPhone("010-1234-5678")).willReturn(true);

        assertThatThrownBy(() -> authService.signup(request))
                .isInstanceOf(DuplicatePhoneException.class);

        verify(jwtProvider, never()).validateSignupToken(any());
        verify(memberRepository, never()).save(any());
    }

    @Test
    @DisplayName("signup - signup token의 role과 요청 role이 다르면 InvalidSignupTokenException 발생")
    void signup_roleMismatchWithSignupToken_throwsException() {
        var request = new SignupRequest("signup-token", MemberRole.EMPLOYER, "홍길동", "010-1234-5678");
        var claims = new SignupTokenClaims(PROVIDER, PROVIDER_USER_ID, EMAIL, MemberRole.WORKER);

        given(memberRepository.existsByPhone("010-1234-5678")).willReturn(false);
        given(jwtProvider.validateSignupToken("signup-token")).willReturn(claims);

        assertThatThrownBy(() -> authService.signup(request))
                .isInstanceOf(InvalidSignupTokenException.class);

        verify(memberRepository, never()).save(any());
    }

    // ----- refresh() -----

    @Test
    @DisplayName("유효한 refresh token으로 요청하면 새 access token을 발급한다")
    void refresh_validToken_returnsNewAccessToken() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Long memberId = 1L;
        Member member = createMember(memberId, MemberRole.WORKER);
        MemberRefreshToken memberRefreshToken = createMemberRefreshToken(
                member, hashedToken, Instant.now(), Instant.now().plusSeconds(3600));

        given(jwtProvider.validateRefreshToken(rawToken)).willReturn(memberId);
        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByMemberIdAndTokenHash(memberId, hashedToken))
                .willReturn(Optional.of(memberRefreshToken));
        given(jwtProvider.createAccessToken(memberId, MemberRole.WORKER)).willReturn("new-access-token");

        RefreshResponse response = authService.refresh(new RefreshRequest(rawToken));

        assertThat(response.accessToken()).isEqualTo("new-access-token");
    }

    @Test
    @DisplayName("리프레시 토큰 자체가 유효하지 않으면(서명/만료 등) 검증 단계에서 예외가 전파된다")
    void refresh_invalidJwt_propagatesException() {
        String rawToken = "invalid-refresh-token";
        given(jwtProvider.validateRefreshToken(rawToken))
                .willThrow(new InvalidTokenException(rawToken));

        assertThatThrownBy(() -> authService.refresh(new RefreshRequest(rawToken)))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("DB에 저장된 refresh token이 없으면 InvalidTokenException 발생")
    void refresh_tokenNotFoundInDb_throwsException() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Long memberId = 1L;
        given(jwtProvider.validateRefreshToken(rawToken)).willReturn(memberId);
        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByMemberIdAndTokenHash(memberId, hashedToken))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> authService.refresh(new RefreshRequest(rawToken)))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("만료된 refresh token이면 revoke 처리 후 InvalidTokenException 발생")
    void refresh_expiredToken_revokesAndThrowsException() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Long memberId = 1L;
        Member member = createMember(memberId, MemberRole.WORKER);
        MemberRefreshToken expiredToken = createMemberRefreshToken(
                member, hashedToken, Instant.now().minusSeconds(120), Instant.now().minusSeconds(60));

        given(jwtProvider.validateRefreshToken(rawToken)).willReturn(memberId);
        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByMemberIdAndTokenHash(memberId, hashedToken))
                .willReturn(Optional.of(expiredToken));

        assertThatThrownBy(() -> authService.refresh(new RefreshRequest(rawToken)))
                .isInstanceOf(InvalidTokenException.class);

        assertThat(expiredToken.isRevoked()).isTrue();
        verify(jwtProvider, never()).createAccessToken(anyLong(), any());
    }

    @Test
    @DisplayName("이미 폐기(revoked)된 refresh token이면 InvalidTokenException 발생")
    void refresh_revokedToken_throwsException() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Long memberId = 1L;
        Member member = createMember(memberId, MemberRole.WORKER);
        MemberRefreshToken revokedToken = createMemberRefreshToken(
                member, hashedToken, Instant.now(), Instant.now().plusSeconds(3600));
        revokedToken.revoke();

        given(jwtProvider.validateRefreshToken(rawToken)).willReturn(memberId);
        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByMemberIdAndTokenHash(memberId, hashedToken))
                .willReturn(Optional.of(revokedToken));

        assertThatThrownBy(() -> authService.refresh(new RefreshRequest(rawToken)))
                .isInstanceOf(InvalidTokenException.class);

        verify(jwtProvider, never()).createAccessToken(anyLong(), any());
    }

    // ----- logout() -----

    @Test
    @DisplayName("logout - 유효한 refresh token이면 revoke 처리한다")
    void logout_validToken_revokesToken() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Member member = createMember(1L, MemberRole.WORKER);
        MemberRefreshToken memberRefreshToken = createMemberRefreshToken(
                member, hashedToken, Instant.now(), Instant.now().plusSeconds(3600));

        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByTokenHash(hashedToken))
                .willReturn(Optional.of(memberRefreshToken));

        authService.logout(new LogoutRequest(rawToken));

        assertThat(memberRefreshToken.isRevoked()).isTrue();
    }

    @Test
    @DisplayName("logout - DB에 저장된 refresh token이 없으면 InvalidTokenException 발생")
    void logout_tokenNotFoundInDb_throwsException() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";

        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByTokenHash(hashedToken))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> authService.logout(new LogoutRequest(rawToken)))
                .isInstanceOf(InvalidTokenException.class);
    }

    @Test
    @DisplayName("logout - 이미 폐기(revoked)된 refresh token이어도 예외 없이 다시 revoke 처리한다")
    void logout_alreadyRevokedToken_revokesAgainWithoutException() {
        String rawToken = "raw-refresh-token";
        String hashedToken = "hashed-refresh-token";
        Member member = createMember(1L, MemberRole.WORKER);
        MemberRefreshToken revokedToken = createMemberRefreshToken(
                member, hashedToken, Instant.now(), Instant.now().plusSeconds(3600));
        revokedToken.revoke();

        given(hasher.hash(rawToken)).willReturn(hashedToken);
        given(refreshTokenRepository.findByTokenHash(hashedToken))
                .willReturn(Optional.of(revokedToken));

        authService.logout(new LogoutRequest(rawToken));

        assertThat(revokedToken.isRevoked()).isTrue();
    }

    // ----- fixtures -----

    private LoginRequest loginRequest(MemberRole role) {
        return new LoginRequest(role, PROVIDER, TOKEN);
    }

    private VerifyRequest verifyRequest(MemberRole role) {
        return new VerifyRequest(role, PROVIDER, TOKEN);
    }

    private Member createMember(Long memberId, MemberRole role) {
        Member member = Member.builder()
                .role(role)
                .phone("010-1234-5678")
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }

    private OAuthAccount createOAuthAccount(
            Member member, OAuthProvider provider, String providerUserId, String email) {
        return OAuthAccount.builder()
                .member(member)
                .provider(provider)
                .providerUserId(providerUserId)
                .email(email)
                .build();
    }

    private MemberRefreshToken createMemberRefreshToken(
            Member member, String tokenHash, Instant issuedAt, Instant expiresAt) {
        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash(tokenHash)
                .issuedAt(issuedAt)
                .expiresAt(expiresAt)
                .build();
    }
}
