CREATE TABLE job_post_work_condition (
    id BIGINT NOT NULL AUTO_INCREMENT,
    job_post_id BIGINT NOT NULL,
    work_condition_id BIGINT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_job_post_work_condition_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT fk_job_post_work_condition_work_condition
        FOREIGN KEY (work_condition_id) REFERENCES work_condition (id),
    CONSTRAINT uq_job_post_work_condition
        UNIQUE (job_post_id, work_condition_id),
    INDEX idx_job_post_work_condition_condition (work_condition_id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
  COMMENT = '공고-근무 조건 중간 테이블';

CREATE TABLE job_post_certification (
    id BIGINT NOT NULL AUTO_INCREMENT,
    job_post_id BIGINT NOT NULL,
    certification_id BIGINT NOT NULL,
    requirement_type VARCHAR(20) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_job_post_certification_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT fk_job_post_certification_certification
        FOREIGN KEY (certification_id) REFERENCES certification (id),
    CONSTRAINT uq_job_post_certification
        UNIQUE (job_post_id, certification_id),
    CONSTRAINT ck_job_post_certification_requirement_type
        CHECK (requirement_type IN ('REQUIRED', 'PREFERRED')),
    INDEX idx_job_post_certification_certification (certification_id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
  COMMENT = '공고-자격증 중간 테이블';
