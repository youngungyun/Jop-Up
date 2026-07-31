package com.ssafy.jobup.global.security.exception;

import lombok.Getter;

/**
 * 401 응답에 실릴 표현 정보.
 * <p>
 * 인증 예외가 스스로 어떤 응답이 되어야 하는지 알고 있으므로
 * {@link com.ssafy.jobup.global.security.JwtAuthenticationEntryPoint}는
 * 예외 타입을 분기할 필요가 없다.
 */
@Getter
public enum AuthenticationError {

    EXPIRED_ACCESS_TOKEN("Expired Token", "Token is expired.", "TOKEN_EXPIRED"),
    INVALID_ACCESS_TOKEN("Invalid Token", "Token is invalid.", "INVALID_TOKEN"),

    /**
     * {@link AuthenticationErrorSource}를 구현하지 않은 인증 예외의 기본값.
     * 토큰이 아예 없는 경우도 여기로 온다.
     */
    UNKNOWN("Unauthorized", "Authorization is failed.", "INVALID_TOKEN");

    private final String title;
    private final String detail;
    private final String errorCode;

    AuthenticationError(String title, String detail, String errorCode) {
        this.title = title;
        this.detail = detail;
        this.errorCode = errorCode;
    }
}
