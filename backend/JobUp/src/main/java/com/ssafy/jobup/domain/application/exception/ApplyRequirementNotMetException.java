package com.ssafy.jobup.domain.application.exception;

/**
 * 공고가 요구하는 신청 자격(필수 자격증·최소 신뢰 점수)을 충족하지 못한 채
 * 신청을 시도한 경우 → 409.
 * <p>
 * 프론트가 버튼을 잠가 걸러 주지만, 화면이 낡거나 API를 직접 호출하는 경우를
 * 대비한 서버측 최종 방어선이다.
 */
public class ApplyRequirementNotMetException extends RuntimeException {

    public ApplyRequirementNotMetException(String message) {
        super(message);
    }
}
