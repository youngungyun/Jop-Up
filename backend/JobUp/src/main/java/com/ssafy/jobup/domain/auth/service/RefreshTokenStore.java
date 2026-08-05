package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenHasher;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenInfo;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.repository.MemberRefreshTokenRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;

/**
 * refresh token 의 발급·조회·폐기를 한 곳에서 담당한다.
 * <p>
 * 원문 토큰은 저장하지 않고 해시만 보관하며, 그 규칙을 아는 유일한 지점이다.
 */
@Component
@RequiredArgsConstructor
public class RefreshTokenStore {

    private final MemberRefreshTokenRepository repository;
    private final RefreshTokenHasher hasher;
    private final RefreshTokenProvider refreshTokenProvider;
    private final Clock clock;

    /**
     * 새 refresh token 을 발급하고 해시를 저장한다.
     *
     * @return 호출자에게 내려줄 원문 토큰
     */
    @Transactional
    public String issue(Member member) {
        repository.revokeAllByMemberId(member.getId(), clock.instant());

        RefreshTokenInfo info = refreshTokenProvider.issue(member.getId());

        repository.save(MemberRefreshToken.builder()
                .member(member)
                .tokenHash(hasher.hash(info.token()))
                .issuedAt(info.issuedAt())
                .expiresAt(info.expiresAt())
                .build());

        return info.token();
    }

    /**
     * 저장된 토큰을 찾아 사용 가능한 상태인지까지 확인한다.
     *
     * @throws InvalidTokenException 저장된 토큰이 없거나 폐기·만료된 경우
     */
    public MemberRefreshToken loadUsable(Long memberId, String rawToken) {
        MemberRefreshToken stored = repository
                .findByMemberIdAndTokenHash(memberId, hasher.hash(rawToken))
                .orElseThrow(() -> new InvalidTokenException(rawToken));

        stored.ensureUsable(clock.instant());

        return stored;
    }

    /**
     * @throws InvalidTokenException 저장된 토큰이 없는 경우
     */
    public void revoke(String rawToken) {
        repository.findByTokenHash(hasher.hash(rawToken))
                .orElseThrow(() -> new InvalidTokenException(rawToken))
                .revoke(clock.instant());
    }
}
