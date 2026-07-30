package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LogoutRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.jwt.AccessTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.willThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AuthSessionServiceTest {

    private static final String RAW_TOKEN = "raw-refresh-token";
    private static final Long MEMBER_ID = 1L;

    @Mock
    private RefreshTokenProvider refreshTokenProvider;

    @Mock
    private RefreshTokenStore refreshTokenStore;

    @Mock
    private AccessTokenProvider accessTokenProvider;

    @InjectMocks
    private AuthSessionService sessionService;

    // ----- refresh() -----

    @Test
    @DisplayName("유효한 refresh token으로 요청하면 새 access token을 발급한다")
    void refresh_validToken_returnsNewAccessToken() {
        Member member = AuthFixtures.member(MEMBER_ID, MemberRole.WORKER);
        MemberRefreshToken stored = AuthFixtures.refreshToken(
                member, "hashed", Instant.now(), Instant.now().plusSeconds(3600));

        given(refreshTokenProvider.verify(RAW_TOKEN)).willReturn(MEMBER_ID);
        given(refreshTokenStore.loadUsable(MEMBER_ID, RAW_TOKEN)).willReturn(stored);
        given(accessTokenProvider.create(MEMBER_ID, MemberRole.WORKER)).willReturn("new-access-token");

        RefreshResponse response = sessionService.refresh(new RefreshRequest(RAW_TOKEN));

        assertThat(response.accessToken()).isEqualTo("new-access-token");
    }

    @Test
    @DisplayName("리프레시 토큰 자체가 유효하지 않으면(서명/만료 등) 검증 단계에서 예외가 전파된다")
    void refresh_invalidJwt_propagatesException() {
        given(refreshTokenProvider.verify(RAW_TOKEN))
                .willThrow(new InvalidTokenException(RAW_TOKEN));

        assertThatThrownBy(() -> sessionService.refresh(new RefreshRequest(RAW_TOKEN)))
                .isInstanceOf(InvalidTokenException.class);

        verify(accessTokenProvider, never()).create(anyLong(), any());
    }

    @Test
    @DisplayName("저장된 토큰이 없거나 쓸 수 없는 상태면 store에서 발생한 예외가 전파된다")
    void refresh_unusableStoredToken_propagatesException() {
        given(refreshTokenProvider.verify(RAW_TOKEN)).willReturn(MEMBER_ID);
        willThrow(new InvalidTokenException(RAW_TOKEN))
                .given(refreshTokenStore).loadUsable(MEMBER_ID, RAW_TOKEN);

        assertThatThrownBy(() -> sessionService.refresh(new RefreshRequest(RAW_TOKEN)))
                .isInstanceOf(InvalidTokenException.class);

        verify(accessTokenProvider, never()).create(anyLong(), any());
    }

    // ----- logout() -----

    @Test
    @DisplayName("logout - store에 폐기를 위임한다")
    void logout_delegatesRevokeToStore() {
        sessionService.logout(new LogoutRequest(RAW_TOKEN));

        verify(refreshTokenStore).revoke(RAW_TOKEN);
    }

    @Test
    @DisplayName("logout - 저장된 refresh token이 없으면 예외가 전파된다")
    void logout_tokenNotFound_propagatesException() {
        willThrow(new InvalidTokenException(RAW_TOKEN))
                .given(refreshTokenStore).revoke(RAW_TOKEN);

        assertThatThrownBy(() -> sessionService.logout(new LogoutRequest(RAW_TOKEN)))
                .isInstanceOf(InvalidTokenException.class);
    }
}
