CREATE TABLE attendance_code (
    id BIGINT NOT NULL AUTO_INCREMENT,
    job_post_id BIGINT NOT NULL,
    code_type VARCHAR(20) NOT NULL COMMENT '(CHECK_IN, CHECK_OUT)',
    code VARCHAR(255) NOT NULL UNIQUE COMMENT '코드별 구분 코드',
    revoked_at DATETIME DEFAULT NULL COMMENT '코드 만료된 시간',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    CONSTRAINT fk_attendance_code_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT uq_attendance_code_job_type
        UNIQUE (job_post_id, code_type),
    CONSTRAINT ck_code_type
        CHECK (code_type IN ('CHECK_IN', 'CHECK_OUT'))
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '공고별 출/퇴근 고유 코드';

CREATE TABLE attendance_record (
    id BIGINT NOT NULL AUTO_INCREMENT,
    job_post_id BIGINT NOT NULL,
    worker_id BIGINT NOT NULL,
    check_in_at DATETIME COMMENT '출근 시간',
    check_in_code_id BIGINT COMMENT '출근 코드 ID',
    check_out_at DATETIME COMMENT '퇴근 시간',
    check_out_code_id BIGINT COMMENT '퇴근 코드 ID',
    status VARCHAR(30) NOT NULL DEFAULT 'NOT_STARTED' COMMENT '출퇴근 상태',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    CONSTRAINT fk_attendance_record_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT fk_attendance_record_member
        FOREIGN KEY (worker_id) REFERENCES member (id),
    CONSTRAINT uq_attendance_record_job_post_worker
        UNIQUE (job_post_id, worker_id),
    CONSTRAINT check_in_before_check_out
        CHECK (check_in_at <= check_out_at),
    CONSTRAINT ck_status
        CHECK (status IN ('NOT_STARTED', 'IN_PROGRESS', 'COMPLETED', 'NO_SHOW'))
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '출/퇴근 기록';