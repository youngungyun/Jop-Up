package com.ssafy.jobup.domain.application.entity;

/**
 * 신청 상태. 취소는 행 삭제가 아니라 상태 전환이고, 재신청은 CANCELED 행의 재활성화다(V9 스키마 주석 참고).
 * <p>
 * 상태 전이 규칙(26.08.02 확정 — 승계 릴레이 포함):
 * <pre>
 *   (신청)      → CONFIRMED  자리가 있으면 즉시 확정 (F14)
 *   (신청)      → WAITING    정원이 차 있으면 대기열 등록 (F16)
 *   WAITING    → OFFERED    공석 발생, 대기 선두에게 승계 제안 (수락 마감 5분, F17)
 *   OFFERED    → CONFIRMED  제안 수락 (예약석 착석 — filled_count 변동 없음)
 *   OFFERED    → WAITING    5분 무응답 → applied_at 리셋하고 대기열 맨 뒤로
 *   OFFERED    → CANCELED   명시적 거절 (본인 의사이므로 대기 종료)
 *   CONFIRMED  → CANCELED   확정자 취소 (F15) — 승계 릴레이 트리거
 *   WAITING    → CANCELED   대기자 취소 (WAITING→CONFIRMED 직행은 금지 — 확정은 반드시 OFFERED 경유)
 *   CANCELED   → CONFIRMED | WAITING   재신청 = 재활성화 (applied_at 리셋)
 * </pre>
 * 대기열 = WAITING 행을 (applied_at, id) 순으로 읽은 것. 규칙의 원본은 문서가 아니라 이 파일.
 */
public enum ApplicationStatus {
    CONFIRMED,  // 확정 (자리 차지)
    WAITING,    // 대기 (applied_at 순서가 곧 대기 순번)
    OFFERED,    // 승계 제안 중 (offer_expires_at까지 수락 가능 — 이 동안 자리는 릴레이에 예약됨)
    CANCELED;   // 취소 (재신청 시 재활성화될 수 있음 — 종착 아님)

    /**
     * 이 상태에서 {@code target}으로 넘어갈 수 있는지.
     * 같은 상태로의 재요청(멱등)은 전이가 아니므로 false다 — 호출부에서 먼저 걸러낸다.
     */
    public boolean canTransitionTo(ApplicationStatus target) {
        return switch (this) {
            case CONFIRMED -> target == CANCELED;
            case WAITING -> target == OFFERED || target == CANCELED;  // 확정은 반드시 OFFERED를 거친다
            case OFFERED -> target == CONFIRMED || target == WAITING || target == CANCELED;
            case CANCELED -> target == CONFIRMED || target == WAITING;
        };
    }
}
