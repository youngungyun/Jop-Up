package com.ssafy.jobup.domain.application.entity;

/**
 * 신청 상태. 취소는 행 삭제가 아니라 상태 전환이고, 재신청은 CANCELED 행의 재활성화다(V9 스키마 주석 참고).
 * <p>
 * 상태 전이 규칙(26.08.01 확정):
 * <pre>
 *   (신청)      → CONFIRMED  자리가 있으면 즉시 확정 (F14, 승인 단계 없음)
 *   (신청)      → WAITING    정원이 차 있으면 대기열 등록 (F16)
 *   WAITING    → CONFIRMED  승계 수락 (F17 — OFFERED 도입 시 정교화 예정)
 *   CONFIRMED  → CANCELED   확정자 취소 (F15)
 *   WAITING    → CANCELED   대기자 취소
 *   CANCELED   → CONFIRMED | WAITING   재신청 = 재활성화 (applied_at 리셋)
 * </pre>
 * 대기열은 별도 구조가 아니라 "WAITING 행을 applied_at 순으로 읽은 것"이다.
 * <p>
 * 규칙을 문서가 아니라 여기에 두는 이유: 구현과 규칙이 어긋나지 않게 하기 위함.
 */
public enum ApplicationStatus {
    CONFIRMED,  // 확정 (자리 차지)
    WAITING,    // 대기 (applied_at 순서가 곧 대기 순번)
    CANCELED;   // 취소 (재신청 시 재활성화될 수 있음 — 종착 아님)

    /**
     * 이 상태에서 {@code target}으로 넘어갈 수 있는지.
     * 같은 상태로의 재요청(멱등)은 전이가 아니므로 false다 — 호출부에서 먼저 걸러낸다.
     */
    public boolean canTransitionTo(ApplicationStatus target) {
        return switch (this) {
            case CONFIRMED -> target == CANCELED;
            case WAITING -> target == CONFIRMED || target == CANCELED;
            case CANCELED -> target == CONFIRMED || target == WAITING;
        };
    }
}
