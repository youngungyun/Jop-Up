CREATE TABLE wallet (
    member_id BIGINT NOT NULL UNIQUE,
    balance BIGINT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    PRIMARY KEY (member_id),
    CONSTRAINT fk_wallet_member
        FOREIGN KEY (member_id) REFERENCES member (id),
    CONSTRAINT ck_wallet_balance CHECK (balance >= 0)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_unicode_ci
COMMENT = '근로자 포인트 지갑';

CREATE TABLE settlement (
    id BIGINT NOT NULL AUTO_INCREMENT,
    attendance_record_id BIGINT NOT NULL UNIQUE,
    worker_id BIGINT NOT NULL,
    job_post_id BIGINT NOT NULL,
    amount BIGINT NOT NULL,
    settled_at DATETIME NOT NULL,

    PRIMARY KEY (id),
    CONSTRAINT fk_settlement_attendance_record
        FOREIGN KEY (attendance_record_id) REFERENCES attendance_record (id),
    CONSTRAINT fk_settlement_member
        FOREIGN KEY (worker_id) REFERENCES member (id),
    CONSTRAINT fk_settlement_job_post
        FOREIGN KEY (job_post_id) REFERENCES job_post (id),
    CONSTRAINT ck_settlement_amount CHECK (amount >= 0)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_unicode_ci
COMMENT = '정산 내역';
