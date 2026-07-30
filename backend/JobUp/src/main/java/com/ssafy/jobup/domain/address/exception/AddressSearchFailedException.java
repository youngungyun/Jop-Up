package com.ssafy.jobup.domain.address.exception;

/**
 * juso 쪽 원인으로 주소 검색이 실패한 경우 (승인키 오류, juso 장애, 비정상 응답).
 * 사용자가 고칠 수 없는 실패이므로 502로 응답한다.
 */
public class AddressSearchFailedException extends RuntimeException {

    public AddressSearchFailedException(String reason) {
        super("주소 검색에 실패했습니다: " + reason);
    }
}
