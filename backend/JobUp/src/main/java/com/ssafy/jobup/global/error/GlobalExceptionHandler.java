package com.ssafy.jobup.global.error;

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
}
