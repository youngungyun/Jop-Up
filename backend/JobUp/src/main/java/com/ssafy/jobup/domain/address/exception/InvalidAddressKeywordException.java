package com.ssafy.jobup.domain.address.exception;

/**
 * 검색어가 검색 조건을 충족하지 못한 경우. 사용자가 고칠 수 있는 실패이므로 400으로 응답한다.
 */
public class InvalidAddressKeywordException extends RuntimeException {

    public InvalidAddressKeywordException() {
        super("검색어를 2자 이상 입력해주세요.");
    }
}
