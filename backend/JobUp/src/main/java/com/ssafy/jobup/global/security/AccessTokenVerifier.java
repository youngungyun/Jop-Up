package com.ssafy.jobup.global.security;

import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;

/**
 * 보안 필터가 액세스 토큰을 검증하기 위해 필요한 것의 전부.
 * <p>
 * 인터페이스를 소비자 쪽(global.security)에 두고 구현을 제공자 쪽(domain.auth.jwt)에 두어
 * global.security → domain.auth 방향의 의존을 뒤집는다. 동시에 필터는 signup/refresh 토큰
 * 발급 같은, 알 필요 없는 기능에 노출되지 않는다.
 */
public interface AccessTokenVerifier {

    AccessTokenClaims verify(String accessToken) throws
            ExpiredAccessTokenException,
            InvalidAccessTokenException;

    record AccessTokenClaims(Long memberId, String role) {
    }
}
