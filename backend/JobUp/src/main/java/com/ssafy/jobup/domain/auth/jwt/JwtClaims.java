package com.ssafy.jobup.domain.auth.jwt;

/**
 * 자체 발급 토큰이 쓰는 커스텀 클레임 이름.
 */
final class JwtClaims {

    static final String TYPE = "type";
    static final String PROVIDER = "provider";
    static final String EMAIL = "email";
    static final String ROLE = "role";

    private JwtClaims() {
    }
}
