package com.ssafy.jobup.global.error;

import com.ssafy.jobup.domain.address.exception.AddressSearchFailedException;
import com.ssafy.jobup.domain.application.entity.IllegalApplicationStateException;
import com.ssafy.jobup.domain.application.exception.ApplyNotAllowedException;
import com.ssafy.jobup.domain.application.exception.ApplyRequirementNotMetException;
import com.ssafy.jobup.domain.application.exception.OfferNotAcceptableException;
import com.ssafy.jobup.domain.address.exception.InvalidAddressKeywordException;
import com.ssafy.jobup.domain.ai.exception.AiServiceFailedException;
import com.ssafy.jobup.domain.ai.exception.AiAgentServiceFailedException;
import com.ssafy.jobup.domain.ai.exception.AiAgentServiceTimeoutException;
import com.ssafy.jobup.domain.ai.exception.InvalidAiFileException;
import com.ssafy.jobup.domain.jobpost.entity.IllegalStateTransitionException;
import com.ssafy.jobup.domain.jobpost.entity.JobPostCancelNotAllowedException;
import com.ssafy.jobup.domain.jobpost.exception.JobPostConditionInvalidException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.multipart.MaxUploadSizeExceededException;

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

    @ExceptionHandler(JobPostConditionInvalidException.class)
    public ResponseEntity<Map<String, String>> handleInvalidJobPostCondition(
            JobPostConditionInvalidException e) {
        return ResponseEntity.badRequest()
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

    // 마감·취소된 공고에 신청 → 409
    @ExceptionHandler(ApplyNotAllowedException.class)
    public ResponseEntity<Map<String, String>> handleApplyNotAllowed(ApplyNotAllowedException e) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("message", e.getMessage()));
    }

    // 신청 자격(필수 자격증·최소 신뢰 점수) 미충족 → 409
    @ExceptionHandler(ApplyRequirementNotMetException.class)
    public ResponseEntity<Map<String, String>> handleApplyRequirementNotMet(
            ApplyRequirementNotMetException e) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("message", e.getMessage()));
    }

    // 만료·처리된 승계 제안에 응답 → 409
    @ExceptionHandler(OfferNotAcceptableException.class)
    public ResponseEntity<Map<String, String>> handleOfferNotAcceptable(OfferNotAcceptableException e) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("message", e.getMessage()));
    }

    // 허용되지 않은 신청 상태 전이 → 409
    @ExceptionHandler(IllegalApplicationStateException.class)
    public ResponseEntity<Map<String, String>> handleIllegalApplicationState(
            IllegalApplicationStateException e) {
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

    // 빈 파일·형식 불일치·AI 서버가 거부한 파일 → 사용자가 파일을 바꿔야 하므로 400
    @ExceptionHandler(InvalidAiFileException.class)
    public ResponseEntity<Map<String, String>> handleInvalidAiFile(InvalidAiFileException e) {
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("message", e.getMessage()));
    }

    // Spring multipart 제한(25MB)을 넘으면 서비스 호출 전 단계에서 413 발생
    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<Map<String, String>> handleMaxUploadSizeExceeded() {
        return ResponseEntity.status(HttpStatus.CONTENT_TOO_LARGE)
                .body(Map.of("message", "파일은 25MB 이하여야 합니다."));
    }

    // FastAPI 연결 실패·타임아웃·5xx·빈 응답 → Spring이 외부 AI의 장애로 502 반환
    // FastAPI 내부 오류 전문은 사용자에게 노출하지 않고 AiService 로그에만 남긴다.
    @ExceptionHandler(AiServiceFailedException.class)
    public ResponseEntity<Map<String, String>> handleAiServiceFailed(AiServiceFailedException e) {
        return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                .body(Map.of("message", "AI 서비스가 일시적으로 응답하지 않습니다."));
    }

    @ExceptionHandler(AiAgentServiceFailedException.class)
    public ResponseEntity<Map<String, String>> handleAiAgentServiceFailed(AiAgentServiceFailedException e) {
        return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                .body(Map.of("message", "AI 에이전트 서비스가 일시적으로 응답하지 않습니다."));
    }

    @ExceptionHandler(AiAgentServiceTimeoutException.class)
    public ResponseEntity<Map<String, String>> handleAiAgentServiceTimeout(AiAgentServiceTimeoutException e) {
        return ResponseEntity.status(HttpStatus.GATEWAY_TIMEOUT)
                .body(Map.of("message", "AI 에이전트 응답 시간이 초과되었습니다."));
    }
}
