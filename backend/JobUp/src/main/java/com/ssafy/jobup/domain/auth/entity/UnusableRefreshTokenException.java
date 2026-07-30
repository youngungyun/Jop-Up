package com.ssafy.jobup.domain.auth.entity;

import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;

/**
 * 저장된 refresh token 이 더 이상 쓸 수 없는 상태일 때 엔티티가 던진다.
 * <p>
 * 기존 401 매핑을 유지하기 위해 {@link InvalidTokenException} 을 상속한다.
 * 사유(revoked / expired)는 메시지로만 남기고 응답에는 노출하지 않는다.
 */
public class UnusableRefreshTokenException extends InvalidTokenException {

    public UnusableRefreshTokenException(String reason) {
        super(null, "사용할 수 없는 refresh token입니다: %s".formatted(reason));
    }
}
