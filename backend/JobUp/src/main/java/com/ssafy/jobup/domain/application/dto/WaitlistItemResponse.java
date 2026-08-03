package com.ssafy.jobup.domain.application.dto;

import java.time.LocalDateTime;

/**
 * 내 대기 신청 한 건 (대기 탭). position = 전체 지원자 중 순번(프론트 정의: recruitCount + 대기번호).
 * status가 OFFERED면 수락 가능 — offerExpiresAt까지.
 */
public record WaitlistItemResponse(
        Long applicationId,
        Long jobPostId,
        String jobTitle,
        LocalDateTime workStartAt,
        LocalDateTime workEndAt,
        Integer pay,
        Integer recruitCount,
        Integer position,
        String status,
        LocalDateTime offerExpiresAt
) {
}
