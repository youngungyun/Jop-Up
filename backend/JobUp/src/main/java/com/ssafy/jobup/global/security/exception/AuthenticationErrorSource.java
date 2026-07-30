package com.ssafy.jobup.global.security.exception;

/**
 * 자신이 어떤 401 응답이 되어야 하는지 아는 인증 예외.
 * <p>
 * 새 인증 예외를 추가할 때 이 인터페이스만 구현하면 되고,
 * EntryPoint 를 수정할 필요가 없다.
 */
public interface AuthenticationErrorSource {

    AuthenticationError authenticationError();
}
