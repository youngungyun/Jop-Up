package com.ssafy.jobup.domain.application.dto;

import java.time.LocalDateTime;

/**
 * 공고에 확정된 근로자 한 명(구인자 상세 화면 명단용).
 * 별도 확정 시각 컬럼이 없어 신청 시각(appliedAt)을 확정 시각으로 내려준다.
 */
public record ConfirmedApplicantResponse(
        Long memberId,
        String name,
        LocalDateTime confirmedAt
) {
}
