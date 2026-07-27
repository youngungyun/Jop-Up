package com.ssafy.jobup.global.error;

import com.ssafy.jobup.domain.address.exception.AddressSearchFailedException;
import com.ssafy.jobup.domain.address.exception.InvalidAddressKeywordException;
import com.ssafy.jobup.domain.jobpost.entity.IllegalStateTransitionException;
import com.ssafy.jobup.domain.jobpost.entity.JobPostCancelNotAllowedException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.util.Map;
import java.util.NoSuchElementException;

/**
 * 전역 예외 처리. 컨트롤러/서비스에서 던진 예외를 적절한 HTTP 상태로 변환한다.
 * 지금은 최소 구성 — 도메인 예외가 늘어나면 케이스를 추가한다.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    // 대상을 못 찾은 경우 → 404
    @ExceptionHandler(NoSuchElementException.class)
    public ResponseEntity<Map<String, String>> handleNotFound(NoSuchElementException e) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(Map.of("message", e.getMessage()));
    }

    // 현재 상태로는 처리할 수 없는 요청(허용되지 않은 상태 전이) → 409
    // 주로 클라이언트 화면이 낡아 실제 상태와 어긋날 때 발생한다.
    @ExceptionHandler(IllegalStateTransitionException.class)
    public ResponseEntity<Map<String, String>> handleIllegalTransition(
            IllegalStateTransitionException e) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("message", e.getMessage()));
    }

    // 근무가 시작돼 취소할 수 없는 경우 → 409
    @ExceptionHandler(JobPostCancelNotAllowedException.class)
    public ResponseEntity<Map<String, String>> handleCancelNotAllowed(
            JobPostCancelNotAllowedException e) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("message", e.getMessage()));
    }

    // 검색어가 조건을 충족하지 못한 경우 → 400
    @ExceptionHandler(InvalidAddressKeywordException.class)
    public ResponseEntity<Map<String, String>> handleInvalidAddressKeyword(
            InvalidAddressKeywordException e) {
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("message", e.getMessage()));
    }

    // 외부 주소 API(juso) 쪽 원인으로 검색이 실패한 경우 → 502
    @ExceptionHandler(AddressSearchFailedException.class)
    public ResponseEntity<Map<String, String>> handleAddressSearchFailed(
            AddressSearchFailedException e) {
        return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                .body(Map.of("message", e.getMessage()));
    }
}
