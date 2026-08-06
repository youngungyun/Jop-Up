package com.ssafy.jobup.domain.jobpost.dto;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 공고 생성 요청 (F04). record라 필드가 곧 요청 JSON의 키가 된다.
 * employerId는 인증(JWT) 도입 전 임시 스텁 — 나중에 로그인 주체에서 꺼내도록 교체한다.
 */
public record JobPostCreateRequest(
        Long employerId,
        String title,
        String description,
        LocalDateTime workStartAt,
        LocalDateTime workEndAt,
        Integer pay,
        String addressBase,
        String addressDetail,
        String bcode,
        String sigunguCode,
        String sido,
        String sigungu,
        Integer recruitCount,
        LocalDateTime applicationDeadline,
        List<Long> workConditionIds,
        List<Long> requiredCertificationIds,
        List<Long> preferredCertificationIds,
        // 신청 최소 신뢰 점수(0-100). 선택값이라 없으면 null(제한 없음).
        Integer minTrustScore
) {
}
