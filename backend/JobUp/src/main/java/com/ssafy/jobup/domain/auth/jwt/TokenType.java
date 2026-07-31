package com.ssafy.jobup.domain.auth.jwt;

/**
 * 자체 발급 토큰의 용도.
 * <p>
 * 모든 토큰이 같은 키로 서명되므로, 용도를 토큰 안에 박아두고 검증할 때 대조하지 않으면
 * 한 용도로 받은 토큰을 다른 용도로 재사용할 수 있다.
 * (예: 가입 절차용 signup 토큰을 액세스 토큰으로 제시)
 */
public enum TokenType {
    ACCESS,
    REFRESH,
    SIGNUP
}
