CREATE TABLE ai_job (
    id VARCHAR(36) NOT NULL,
    type VARCHAR(16) NOT NULL,
    status VARCHAR(16) NOT NULL,
    input_key VARCHAR(512) NOT NULL,
    result_json LONGTEXT NULL,
    error_message VARCHAR(1000) NULL,
    created_at DATETIME(6) NOT NULL,
    updated_at DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    INDEX idx_ai_job_status_created_at (status, created_at)
);
