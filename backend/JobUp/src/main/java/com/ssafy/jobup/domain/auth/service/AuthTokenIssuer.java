package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.jwt.AccessTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import com.ssafy.jobup.domain.member.entity.Member;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * 로그인·회원가입 성공 후 내려줄 토큰 한 쌍을 만든다.
 * 두 흐름이 같은 규칙을 쓰도록 이 조립을 한 곳에 둔다.
 */
@Component
@RequiredArgsConstructor
public class AuthTokenIssuer {

    private final AccessTokenProvider accessTokenProvider;
    private final RefreshTokenStore refreshTokenStore;

    public AuthTokens issueFor(Member member) {
        return new AuthTokens(
                accessTokenProvider.create(member.getId(), member.getRole()),
                refreshTokenStore.issue(member)
        );
    }
}
