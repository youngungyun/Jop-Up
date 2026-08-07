package com.ssafy.jobup.domain.jobpost.dto;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 공고 수정 요청 (F05). PUT이므로 전체 교체 — 아래 필드를 모두 보내야 한다.
 * <p>
 * 필드 구성은 생성 요청(JobPostCreateRequest)에서 employerId만 뺀 것과 같다.
 * 확정 인원(filledCount)·상태(status)·작성자(employerId)는 수정 대상이 아니라 제외한다.
 * 주소 6종은 한 세트로 함께 바뀌어야 한다(코드와 표시용 이름이 어긋나지 않도록).
 */
public record JobPostUpdateRequest(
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
