-- =========================================
-- 공고 지원 (application)
-- 선착순 신청(F13·F14)·대기열(F16)·승계(F17)의 기반 테이블.
-- 대기열은 별도 구조 없이 status=WAITING 행을 applied_at 순으로 읽은 것.
-- created_at/updated_at 없음(의도) — 최초 신청·상태 변경 이력은 보존하지 않기로 결정,
-- 페널티용 취소 이력은 신뢰 시스템이 자체 보관한다.
-- =========================================
CREATE TABLE application (
                             id          BIGINT      NOT NULL AUTO_INCREMENT COMMENT '동률(같은 시각) 신청의 보조 정렬 기준 겸용',
                             job_post_id BIGINT      NOT NULL COMMENT 'FK -> job_post.id',
                             member_id   BIGINT      NOT NULL COMMENT 'FK -> member.id, 신청한 근로자',
                             status      VARCHAR(20) NOT NULL COMMENT 'CONFIRMED(확정) / WAITING(대기) / CANCELED(취소)',
                             applied_at  DATETIME(6) NOT NULL COMMENT '신청 시각(서버 기준, 마이크로초) — 선착순·대기 순번의 유일한 기준. 재신청(재활성화) 시 갱신됨',
                             PRIMARY KEY (id),
                             CONSTRAINT fk_application_job_post
                                 FOREIGN KEY (job_post_id) REFERENCES job_post (id),
                             CONSTRAINT fk_application_member
                                 FOREIGN KEY (member_id) REFERENCES member (id),
                             CONSTRAINT uk_application_job_post_member
                                 UNIQUE (job_post_id, member_id),
                             CONSTRAINT ck_application_status
                                 CHECK (status IN ('CONFIRMED', 'WAITING', 'CANCELED'))
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '공고 지원(신청)';
