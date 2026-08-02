CREATE TABLE trust_score
(
    worker_id  BIGINT   NOT NULL,
    score      INT      NOT NULL DEFAULT 50 COMMENT '신뢰 점수 (0-100)',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    primary key (worker_id),
    CONSTRAINT fk_trust_score_member
        FOREIGN KEY (worker_id) REFERENCES member (id),
    CONSTRAINT ck_trust_score_range
        CHECK (score BETWEEN 0 AND 100)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_unicode_ci
COMMENT = '근로자 신뢰 점수';

CREATE TABLE trust_penalty_event (
    id BIGINT NOT NULL AUTO_INCREMENT,
    worker_id BIGINT NOT NULL,
    job_post_id BIGINT NOT NULL,
    event_type VARCHAR(20) NOT NULL COMMENT '(NO_SHOW, LATE_CANCEL)',
    points INT NOT NULL COMMENT '감소 폭 (양수)',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    primary key (id),
    CONSTRAINT fk_trust_penalty_event_member
        FOREIGN KEY (worker_id) REFERENCES member (id),
    CONSTRAINT fk_trust_penalty_event_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT uq_trust_penalty_event
        UNIQUE (worker_id, job_post_id, event_type),
    CONSTRAINT ck_trust_penalty_event_type
        CHECK (event_type IN ('NO_SHOW', 'LATE_CANCEL')),
    CONSTRAINT ck_trust_penalty_event_points
        CHECK (points >= 0)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '신뢰 감소 이벤트';

CREATE TABLE worker_survey (
    id BIGINT NOT NULL AUTO_INCREMENT,
    attendance_record_id BIGINT NOT NULL UNIQUE,
    job_matched_posting BOOLEAN NULL COMMENT '공고과 맞는 작업 응답 (NULL = 미응답)',
    finished_on_time BOOLEAN NULL COMMENT '종료 시간에 맞춰 퇴근 여부 응답 (NULL = 미응답)',
    was_friendly BOOLEAN NULL COMMENT '친절했는지 응답 (NULL = 미응답)',
    skipped BOOLEAN NOT NULL DEFAULT FALSE COMMENT '스킵 여부',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    primary key (id),
    CONSTRAINT fk_worker_survey_attendance_record
        FOREIGN KEY (attendance_record_id) REFERENCES attendance_record (id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '근로자가 퇴근 후 설문';

CREATE TABLE employer_survey (
    id BIGINT NOT NULL AUTO_INCREMENT,
    attendance_record_id BIGINT NOT NULL UNIQUE,
    worked_diligently BOOLEAN NULL COMMENT '성실하게 일 했는지 응답 (NULL = 미응답)',
    would_rehire BOOLEAN NULL COMMENT '다시 고용하고 싶은지 응답 (NULL = 미응답)',
    arrived_on_time BOOLEAN NULL COMMENT '제시간에 출근 했는지 응답 (NULL = 미응답)',
    skipped BOOLEAN NOT NULL DEFAULT FALSE COMMENT '스킵 여부',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    CONSTRAINT fk_employer_survey_attendance_record
        FOREIGN KEY (attendance_record_id) REFERENCES attendance_record (id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '고용주가 퇴근 후 설문';

INSERT INTO trust_score (worker_id, score)
SELECT id, 50 FROM member WHERE role = 'WORKER';