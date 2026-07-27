package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.response.AuthResult;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupRequiredResponse;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenHasher;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenInfo;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.MemberRefreshTokenRepository;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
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

    @Mock
    private JwtProvider jwtProvider;

    @Mock
    private ProviderTokenExtractorManager extractorManager;

    @Mock
    private OAuthAccountRepository oAuthAccountRepository;

    @Mock
    private MemberRefreshTokenRepository refreshTokenRepository;

    @Mock
    private RefreshTokenHasher hasher;

    @InjectMocks
    private AuthService authService;

    @Test
    @DisplayName("잘못된 토큰으로 OAuthException 예외 발생")
    void loginIfExistingMember_invalid_token_extract_exception() {
        given(extractorManager.extract(OAuthProvider.KAKAO, "token"))
                .willThrow(InvalidTokenException.class);
        var request = createRequest();
        assertThatThrownBy(() -> {
            authService.loginIfExistingMember(request);
        }).isInstanceOf(OAuthException.class);
    }

    @Test
    @DisplayName("데이터베이스에 존재하지 않는 회원에게 SignupRequiredResponse 응답")
    void loginIfExistingMember_nonexsistent_member() {
        var request = createRequest();
        String providerUserId = "provider_user_id";
        String email = "test@example.com";
        given(extractorManager.extract(OAuthProvider.KAKAO, "token"))
                .willReturn(new ProviderUserInfo(providerUserId, email));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(
                request.provider(), providerUserId))
                .willReturn(Optional.empty());
        given(jwtProvider.createSignupToken(request.provider(), providerUserId, email))
                .willReturn("signup-token");

        AuthResult result = authService.loginIfExistingMember(request);

        assertThat(result).isInstanceOfSatisfying(SignupRequiredResponse.class, response -> {
            assertThat(response.signupToken()).isEqualTo("signup-token");
        });
    }

    @Test
    @DisplayName("데이터베이스에 존재하는 회원에게 LoginResponse로 토큰 발급")
    void loginIfExistingMember_existent_member() {
        var request = createRequest();
        String providerUserId = "provider_user_id";
        Long memberId = 1L;
        given(extractorManager.extract(OAuthProvider.KAKAO, "token"))
                .willReturn(new ProviderUserInfo(providerUserId, "test@example.com"));
        given(oAuthAccountRepository.findByProviderAndProviderUserId(
                request.provider(), providerUserId))
                .willReturn(Optional.of(createOAuthAccount(memberId, request.provider(), providerUserId)));
        given(jwtProvider.createAccessToken(memberId, MemberRole.WORKER)).willReturn("access-token");
        given(jwtProvider.createRefreshToken(memberId))
                .willReturn(new RefreshTokenInfo("refresh-token", Instant.now(), Instant.now().plusSeconds(3600)));

        AuthResult result = authService.loginIfExistingMember(request);

        assertThat(result).isInstanceOfSatisfying(LoginResponse.class, response -> {
            assertThat(response.isSigned()).isTrue();
            assertThat(response.tokens().accessToken()).isEqualTo("access-token");
            assertThat(response.tokens().refreshToken()).isEqualTo("refresh-token");
        });
    }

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

    private MemberRefreshToken createMemberRefreshToken(
            Member member, String tokenHash, Instant issuedAt, Instant expiresAt) {
        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash(tokenHash)
                .issuedAt(issuedAt)
                .expiresAt(expiresAt)
                .build();
    }

    private LoginRequest createRequest() {
        return new LoginRequest(OAuthProvider.KAKAO, "token");
    }

    private OAuthAccount createOAuthAccount(Long memberId, OAuthProvider provider, String providerUserId) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .phone("010-1234-5678")
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);

        return OAuthAccount.builder()
                .member(member)
                .provider(provider)
                .providerUserId(providerUserId)
                .email("test@example.com")
                .build();
    }
}