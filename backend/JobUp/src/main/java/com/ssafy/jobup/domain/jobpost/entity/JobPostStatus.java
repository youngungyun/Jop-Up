package com.ssafy.jobup.domain.jobpost.entity;

import java.util.Set;

/**
 * 공고 상태. DB(job_post.status VARCHAR(20) + CHECK)와 값이 1:1로 대응된다.
 * 취소·마감은 행 삭제가 아니라 상태 전환이다(V1 스키마 주석 참고).
 * <p>
 * 상태 전이 규칙(26.07.23 확정):
 * <pre>
 *   OPEN   → CLOSED, CANCELED
 *   CLOSED → COMPLETED, CANCELED   (마감 후 취소 허용)
 *   CANCELED, COMPLETED            → 종착, 더 이상 전이 없음
 * </pre>
 * 규칙을 문서가 아니라 여기에 두는 이유: 구현과 규칙이 어긋나지 않게 하기 위함.
 */
public enum JobPostStatus {
    OPEN,       // 모집 중
    CLOSED,     // 마감 (고용주가 마감했거나 정원 충족)
    CANCELED,   // 고용주 취소 (종착)
    COMPLETED;  // 근무 완료 (종착)

    /**
     * 이 상태에서 {@code target}으로 넘어갈 수 있는지.
     * 같은 상태로의 재요청(멱등)은 전이가 아니므로 false다 — 호출부에서 먼저 걸러낸다.
     */
    public boolean canTransitionTo(JobPostStatus target) {
        return switch (this) {
            case OPEN -> Set.of(CLOSED, CANCELED).contains(target);
            case CLOSED -> Set.of(COMPLETED, CANCELED).contains(target);
            case CANCELED, COMPLETED -> false;
        };
    }
}
