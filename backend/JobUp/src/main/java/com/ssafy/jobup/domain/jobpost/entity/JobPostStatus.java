package com.ssafy.jobup.domain.jobpost.entity;

/**
 * 공고 상태. 취소·마감은 행 삭제가 아니라 상태 전환이다(V1 스키마 주석 참고).
 * <p>
 * 상태 전이 규칙(26.07.23 확정):
 * <pre>
 *   OPEN   → CLOSED    모집 마감기한 도달 시 시스템이 자동 전환
 *   OPEN   → CANCELED  구인자 취소
 *   CLOSED → CANCELED  구인자 취소 (근무 시작 전까지)
 *   CANCELED           종착
 * </pre>
 * 정원이 다 차도 상태는 OPEN을 유지한다 — 마감 전까지 대기열을 받아야 하기 때문이다(F16).
 * 근무 완료는 공고가 아니라 개별 신청(application) 단위의 사실이므로 여기에 상태를 두지 않는다.
 * 공고의 근무 종료 여부가 필요하면 work_end_at으로 계산한다.
 * <p>
 * 규칙을 문서가 아니라 여기에 두는 이유: 구현과 규칙이 어긋나지 않게 하기 위함.
 */
public enum JobPostStatus {
    OPEN,      // 모집 중 (정원이 차도 유지 — 대기열을 받는다)
    CLOSED,    // 마감 (모집 마감기한 도달)
    CANCELED;  // 구인자 취소 (종착)

    /**
     * 이 상태에서 {@code target}으로 넘어갈 수 있는지.
     * 같은 상태로의 재요청(멱등)은 전이가 아니므로 false다 — 호출부에서 먼저 걸러낸다.
     */
    public boolean canTransitionTo(JobPostStatus target) {
        return switch (this) {
            case OPEN -> target == CLOSED || target == CANCELED;
            case CLOSED -> target == CANCELED;
            case CANCELED -> false;
        };
    }
}
