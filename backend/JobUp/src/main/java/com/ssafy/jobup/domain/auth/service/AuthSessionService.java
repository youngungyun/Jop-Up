package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LogoutRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.jwt.AccessTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 발급된 세션(토큰) 관리 — 액세스 토큰 재발급과 로그아웃.
 */
@Service
@RequiredArgsConstructor
public class AuthSessionService {

    private final RefreshTokenProvider refreshTokenProvider;
    private final RefreshTokenStore refreshTokenStore;
    private final AccessTokenProvider accessTokenProvider;

    /**
     * 만료된 토큰을 폐기한 뒤 예외를 던지므로 롤백을 막아야 폐기가 남는다.
     *
     * @throws InvalidTokenException 서명이 깨졌거나, 저장돼 있지 않거나, 폐기·만료된 토큰
     */
    @Transactional(noRollbackFor = InvalidTokenException.class)
    public RefreshResponse refresh(RefreshRequest request) {
        String refreshToken = request.refreshToken();
        Long memberId = refreshTokenProvider.verify(refreshToken);

        MemberRefreshToken stored = refreshTokenStore.loadUsable(memberId, refreshToken);
        MemberRole role = stored.getMember().getRole();

        return new RefreshResponse(accessTokenProvider.create(memberId, role));
    }

    /**
     * @throws InvalidTokenException 저장돼 있지 않은 토큰
     */
    @Transactional
    public void logout(LogoutRequest request) {
        refreshTokenStore.revoke(request.refreshToken());
    }
}
