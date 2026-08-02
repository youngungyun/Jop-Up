-- =========================================
-- 승계 릴레이 (F17) 지원: application에 OFFERED 상태와 제안 만료시각 추가.
-- 릴레이 규칙: 확정자 취소 → 대기 선두 OFFERED(5분) → 수락=확정 / 거절=취소 / 만료=맨뒤 → 다음 순번.
-- 제안 중에는 자리가 릴레이에 예약됨 (filled_count 유지 — 결정 기록: notes 참고).
-- =========================================
ALTER TABLE application
    ADD COLUMN offer_expires_at DATETIME(6) NULL
        COMMENT '승계 제안 수락 마감시각 (OFFERED일 때만 값 존재, 제안 후 5분)' AFTER applied_at;

ALTER TABLE application
    DROP CONSTRAINT ck_application_status;

ALTER TABLE application
    ADD CONSTRAINT ck_application_status
        CHECK (status IN ('CONFIRMED', 'WAITING', 'OFFERED', 'CANCELED'));
