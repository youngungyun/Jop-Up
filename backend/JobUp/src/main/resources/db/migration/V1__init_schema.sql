-- =====================================================================
-- 잡업(JobUp) v1 - 초기 스키마
-- 기준 문서: DB 구조 초안 v1 (기획서 v2 / 요구사항명세서 v4.5)
-- 대상: MySQL 8.0+ / InnoDB / utf8mb4
-- Flyway: V1__init_schema.sql
--
-- 생성 순서는 FK 의존성을 따른다.
-- 삭제 정책 기본값은 RESTRICT(=MySQL 기본 NO ACTION)이며,
-- 소유 관계가 명확한 종속 테이블만 ON DELETE CASCADE를 건다.
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 8. 공통 마스터
-- ---------------------------------------------------------------------

CREATE TABLE admin_districts (
    code        VARCHAR(20)  NOT NULL COMMENT '행정표준코드',
    name        VARCHAR(50)  NOT NULL COMMENT '예: 광주광역시 북구',
    parent_code VARCHAR(20)  NULL     COMMENT '시/도 → 구/군 계층 (자기참조)',
    PRIMARY KEY (code),
    CONSTRAINT fk_admin_districts_parent
        FOREIGN KEY (parent_code) REFERENCES admin_districts (code),
    KEY idx_admin_districts_parent (parent_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '행정구역 마스터 (F08, NF6)';

-- ---------------------------------------------------------------------
-- 2. 회원 · 프로필 (F01~F03)
-- ---------------------------------------------------------------------

CREATE TABLE users (
    id           BIGINT       NOT NULL AUTO_INCREMENT,
    kakao_id     VARCHAR(64)  NOT NULL COMMENT '카카오 소셜 로그인 고유 식별자 (F01)',
    name         VARCHAR(50)  NOT NULL,
    phone        VARCHAR(20)  NOT NULL COMMENT 'F02 최소 정보',
    primary_role ENUM('WORKER','EMPLOYER') NOT NULL COMMENT '가입 시 선택한 기본 역할 (모드 전환 F07과 별개, 데이터 소유권 판단용)',
    status       ENUM('ACTIVE','SUSPENDED','WITHDRAWN') NOT NULL DEFAULT 'ACTIVE' COMMENT '누적 페널티 이용 제한 (F24)',
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_users_kakao_id (kakao_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '인증 주체 계정 (F01, F07)';

CREATE TABLE worker_profiles (
    user_id             BIGINT       NOT NULL COMMENT 'users.id와 1:1',
    trust_score         INT          NOT NULL DEFAULT 100 COMMENT '신뢰(페널티) 점수 F23',
    address_text        VARCHAR(255) NULL     COMMENT '등록 주소 원문 (F08)',
    admin_district_code VARCHAR(20)  NULL     COMMENT '소속 행정구역 (F08, NF6)',
    created_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id),
    CONSTRAINT fk_worker_profiles_user
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_worker_profiles_district
        FOREIGN KEY (admin_district_code) REFERENCES admin_districts (code),
    KEY idx_worker_profiles_district (admin_district_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '근로자 프로필 (F02, F23)';

CREATE TABLE certificate_modules (
    id                  BIGINT       NOT NULL AUTO_INCREMENT,
    worker_id           BIGINT       NOT NULL,
    name                VARCHAR(100) NOT NULL COMMENT '예: 지게차 면허',
    verification_status ENUM('MOCK_VERIFIED','UNVERIFIED') NOT NULL DEFAULT 'UNVERIFIED',
    created_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_certificate_modules_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id) ON DELETE CASCADE,
    KEY idx_certificate_modules_worker_name (worker_id, name)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '자격증·면허 모듈 (F03)';

CREATE TABLE career_modules (
    id          BIGINT       NOT NULL AUTO_INCREMENT,
    worker_id   BIGINT       NOT NULL,
    industry    VARCHAR(100) NOT NULL COMMENT '업종',
    description VARCHAR(255) NULL     COMMENT '경력 설명',
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_career_modules_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id) ON DELETE CASCADE,
    KEY idx_career_modules_worker_industry (worker_id, industry)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '업종 경력 모듈 (F03)';

CREATE TABLE intro_modules (
    worker_id  BIGINT       NOT NULL,
    intro_text VARCHAR(200) NULL,
    tags       VARCHAR(255) NULL COMMENT '콤마 구분(초안 단순화). 필터 조건으로 쓰이면 intro_tags 정규화 필요',
    updated_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (worker_id),
    CONSTRAINT fk_intro_modules_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id) ON DELETE CASCADE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '한줄 자기소개·태그 모듈 (F03, 1:1)';

CREATE TABLE availability_modules (
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    worker_id         BIGINT      NOT NULL,
    day_of_week       TINYINT     NOT NULL COMMENT '0=일 ~ 6=토',
    start_time        TIME        NOT NULL,
    end_time          TIME        NOT NULL,
    preferred_job_type VARCHAR(50) NULL,
    created_at        DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_availability_modules_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id) ON DELETE CASCADE,
    CONSTRAINT ck_availability_day_of_week CHECK (day_of_week BETWEEN 0 AND 6),
    KEY idx_availability_modules_worker_day (worker_id, day_of_week)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '가용 시간대·선호 근무유형 모듈 (F03)';

CREATE TABLE wallets (
    worker_id  BIGINT   NOT NULL,
    balance    BIGINT   NOT NULL DEFAULT 0 COMMENT '가상 포인트 잔액',
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (worker_id),
    CONSTRAINT fk_wallets_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id),
    CONSTRAINT ck_wallets_balance CHECK (balance >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '근로자 1인 1지갑 (F22)';

-- ---------------------------------------------------------------------
-- 3. 공고 (F04~F07)
-- ---------------------------------------------------------------------

CREATE TABLE businesses (
    id                  BIGINT       NOT NULL AUTO_INCREMENT,
    owner_user_id       BIGINT       NOT NULL COMMENT '고용주 계정',
    business_name       VARCHAR(100) NOT NULL,
    address_text        VARCHAR(255) NULL,
    admin_district_code VARCHAR(20)  NULL,
    contact_phone       VARCHAR(20)  NULL,
    created_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_businesses_owner
        FOREIGN KEY (owner_user_id) REFERENCES users (id),
    CONSTRAINT fk_businesses_district
        FOREIGN KEY (admin_district_code) REFERENCES admin_districts (code),
    KEY idx_businesses_owner (owner_user_id),
    KEY idx_businesses_district (admin_district_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '사업장 (F04)';

CREATE TABLE job_postings (
    id                  BIGINT       NOT NULL AUTO_INCREMENT,
    business_id         BIGINT       NOT NULL,
    title               VARCHAR(100) NOT NULL,
    description         TEXT         NULL,
    work_date           DATE         NOT NULL,
    start_time          TIME         NOT NULL,
    end_time            TIME         NOT NULL,
    location_text       VARCHAR(255) NOT NULL,
    admin_district_code VARCHAR(20)  NULL COMMENT 'F08 탐색 기준',
    pay_type            ENUM('FIXED','HOURLY') NOT NULL,
    pay_amount          INT          NOT NULL COMMENT '시급 또는 총액',
    capacity            INT          NOT NULL COMMENT '정원 N명',
    confirmed_count     INT          NOT NULL DEFAULT 0 COMMENT '동시성 제어용 카운터 (NF1)',
    version             BIGINT       NOT NULL DEFAULT 0 COMMENT '낙관적 락 (JPA @Version)',
    min_trust_score     INT          NULL COMMENT '신청 자격 하한선 (F04)',
    status              ENUM('OPEN','CLOSED','CANCELED','COMPLETED') NOT NULL DEFAULT 'OPEN',
    created_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_job_postings_business
        FOREIGN KEY (business_id) REFERENCES businesses (id),
    CONSTRAINT fk_job_postings_district
        FOREIGN KEY (admin_district_code) REFERENCES admin_districts (code),
    -- NF1 최후 방어선: 애플리케이션 락이 뚫려도 정원 초과 커밋을 DB가 거부한다.
    CONSTRAINT ck_job_postings_capacity CHECK (confirmed_count >= 0 AND confirmed_count <= capacity),
    CONSTRAINT ck_job_postings_pay CHECK (pay_amount >= 0),
    KEY idx_job_postings_search (admin_district_code, work_date, status),
    KEY idx_job_postings_business (business_id, status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '공고 (F05, F09) — 성별·연령 컬럼은 NF5에 따라 두지 않는다';

CREATE TABLE job_required_modules (
    id             BIGINT       NOT NULL AUTO_INCREMENT,
    job_posting_id BIGINT       NOT NULL,
    module_type    ENUM('CERTIFICATE','CAREER','INTRO','AVAILABILITY') NOT NULL,
    required_value VARCHAR(100) NULL COMMENT '예: 자격증명 "지게차 면허"',
    created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_job_required_modules_posting
        FOREIGN KEY (job_posting_id) REFERENCES job_postings (id) ON DELETE CASCADE,
    KEY idx_job_required_modules_posting (job_posting_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '신청 자격 조건 (F10, F35 매칭 판정 기준)';

-- ---------------------------------------------------------------------
-- 4. 매칭 — 선착순 신청 · 대기열 (F13~F17, NF1, NF2)
-- ---------------------------------------------------------------------

CREATE TABLE applications (
    id             BIGINT       NOT NULL AUTO_INCREMENT,
    job_posting_id BIGINT       NOT NULL,
    worker_id      BIGINT       NOT NULL,
    status         ENUM('CONFIRMED','CANCELED','NO_SHOW','COMPLETED') NOT NULL,
    applied_at     DATETIME(3)  NOT NULL COMMENT '밀리초 — 선착순 판정 기준 (F13)',
    confirmed_at   DATETIME     NULL,
    canceled_at    DATETIME     NULL,
    cancel_reason  VARCHAR(255) NULL,
    PRIMARY KEY (id),
    -- 중복 신청 방지 = 재시도 멱등성의 근거 제약 (F13)
    UNIQUE KEY uk_applications_posting_worker (job_posting_id, worker_id),
    CONSTRAINT fk_applications_posting
        FOREIGN KEY (job_posting_id) REFERENCES job_postings (id),
    CONSTRAINT fk_applications_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id),
    KEY idx_applications_worker_status (worker_id, status),
    KEY idx_applications_posting_status (job_posting_id, status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '신청/확정 (F13, NF1)';

CREATE TABLE waitlist_entries (
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    job_posting_id    BIGINT      NOT NULL,
    worker_id         BIGINT      NOT NULL,
    queue_position    INT         NOT NULL COMMENT '신청 순서',
    status            ENUM('WAITING','PROPOSED','ACCEPTED','EXPIRED','DECLINED') NOT NULL DEFAULT 'WAITING',
    applied_at        DATETIME(3) NOT NULL COMMENT '대기열 진입 시각',
    proposed_at       DATETIME    NULL COMMENT '승계 제안 발송 시각',
    proposal_deadline DATETIME    NULL COMMENT '수락 제한 시간 (수치 결정 대기)',
    responded_at      DATETIME    NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uk_waitlist_posting_worker (job_posting_id, worker_id),
    UNIQUE KEY uk_waitlist_posting_position (job_posting_id, queue_position),
    CONSTRAINT fk_waitlist_posting
        FOREIGN KEY (job_posting_id) REFERENCES job_postings (id),
    CONSTRAINT fk_waitlist_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id),
    KEY idx_waitlist_posting_status_pos (job_posting_id, status, queue_position),
    KEY idx_waitlist_deadline (status, proposal_deadline)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '대기열 (F16~F17). 미응답에는 페널티가 없어 penalty_events와 연결되지 않는다';

-- ---------------------------------------------------------------------
-- 5. 출퇴근 인증 · 정산 (F06, F18~F22)
-- ---------------------------------------------------------------------

CREATE TABLE qr_tokens (
    id             BIGINT       NOT NULL AUTO_INCREMENT,
    job_posting_id BIGINT       NOT NULL,
    token_type     ENUM('CHECK_IN','CHECK_OUT','COMBINED') NOT NULL,
    token_value    VARCHAR(255) NOT NULL COMMENT '서버 검증 가능한 서명/토큰 값',
    issue_mode     ENUM('STATIC','ROTATING','PER_POSTING') NOT NULL,
    valid_from     DATETIME     NULL,
    valid_until    DATETIME     NULL,
    status         ENUM('ACTIVE','EXPIRED') NOT NULL DEFAULT 'ACTIVE',
    created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_qr_tokens_value (token_value),
    CONSTRAINT fk_qr_tokens_posting
        FOREIGN KEY (job_posting_id) REFERENCES job_postings (id),
    KEY idx_qr_tokens_posting_status (job_posting_id, status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT 'QR 토큰 (F18). 발급 방식·통합 여부 결정 대기 → 세 모드 모두 수용';

CREATE TABLE attendance_records (
    application_id        BIGINT   NOT NULL COMMENT 'applications.id와 1:1',
    check_in_at           DATETIME NULL COMMENT 'F19',
    check_in_qr_token_id  BIGINT   NULL,
    check_out_at          DATETIME NULL COMMENT 'F21',
    check_out_qr_token_id BIGINT   NULL,
    actual_work_minutes   INT      NULL COMMENT '퇴근 인증 시 산정',
    no_show_detected_at   DATETIME NULL COMMENT '스케줄러 감지 (F20)',
    status                ENUM('NOT_STARTED','IN_PROGRESS','COMPLETED','NO_SHOW') NOT NULL DEFAULT 'NOT_STARTED',
    PRIMARY KEY (application_id),
    CONSTRAINT fk_attendance_application
        FOREIGN KEY (application_id) REFERENCES applications (id),
    CONSTRAINT fk_attendance_checkin_token
        FOREIGN KEY (check_in_qr_token_id) REFERENCES qr_tokens (id),
    CONSTRAINT fk_attendance_checkout_token
        FOREIGN KEY (check_out_qr_token_id) REFERENCES qr_tokens (id),
    -- F20 노쇼 스캔 배치용: status + 미출근 건 조회
    KEY idx_attendance_status_checkin (status, check_in_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '출퇴근 기록 (F19~F21)';

CREATE TABLE settlements (
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    application_id    BIGINT      NOT NULL,
    calculation_basis ENUM('ACTUAL_TIME','FIXED_AMOUNT') NOT NULL,
    amount            INT         NOT NULL,
    calculated_at     DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    idempotency_key   VARCHAR(64) NOT NULL COMMENT '퇴근 인증 요청 기준 키',
    PRIMARY KEY (id),
    -- 이중 지급 방지의 근거 제약 (NF2)
    UNIQUE KEY uk_settlements_application (application_id),
    UNIQUE KEY uk_settlements_idempotency (idempotency_key),
    CONSTRAINT fk_settlements_application
        FOREIGN KEY (application_id) REFERENCES applications (id),
    CONSTRAINT ck_settlements_amount CHECK (amount >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '정산 (F22, NF2)';

CREATE TABLE point_transactions (
    id            BIGINT   NOT NULL AUTO_INCREMENT,
    wallet_id     BIGINT   NOT NULL COMMENT 'wallets.worker_id',
    settlement_id BIGINT   NULL COMMENT '향후 차감/조정 대비 NULL 허용',
    amount        BIGINT   NOT NULL COMMENT '증감액(부호 포함)',
    type          ENUM('EARN','ADJUST') NOT NULL,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_point_tx_wallet
        FOREIGN KEY (wallet_id) REFERENCES wallets (worker_id),
    CONSTRAINT fk_point_tx_settlement
        FOREIGN KEY (settlement_id) REFERENCES settlements (id),
    -- 정산 1건당 지급 트랜잭션 1건 (NULL은 중복 제약에서 제외되므로 ADJUST는 자유)
    UNIQUE KEY uk_point_tx_settlement (settlement_id),
    KEY idx_point_tx_wallet_created (wallet_id, created_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '포인트 원장 (F22)';

-- ---------------------------------------------------------------------
-- 6. 신뢰 시스템 (F23~F27)
-- ---------------------------------------------------------------------

CREATE TABLE penalty_events (
    id             BIGINT   NOT NULL AUTO_INCREMENT,
    worker_id      BIGINT   NOT NULL,
    application_id BIGINT   NOT NULL COMMENT '근거가 된 신청 건',
    event_type     ENUM('NO_SHOW','LATE_CANCEL') NOT NULL,
    points         INT      NOT NULL COMMENT '차감 점수',
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    -- 같은 신청 건에 같은 사유로 두 번 차감되지 않도록
    UNIQUE KEY uk_penalty_application_type (application_id, event_type),
    CONSTRAINT fk_penalty_worker
        FOREIGN KEY (worker_id) REFERENCES worker_profiles (user_id),
    CONSTRAINT fk_penalty_application
        FOREIGN KEY (application_id) REFERENCES applications (id),
    KEY idx_penalty_worker_created (worker_id, created_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '페널티 이력 (F23~F24). worker_profiles.trust_score는 이 이력의 현재값 캐시';

CREATE TABLE worker_surveys (
    application_id      BIGINT   NOT NULL,
    q1_task_matched     BOOLEAN  NULL COMMENT 'NULL=스킵',
    q2_would_work_again BOOLEAN  NULL,
    q3_left_on_time     BOOLEAN  NULL,
    skipped             BOOLEAN  NOT NULL DEFAULT FALSE,
    responded_at        DATETIME NULL,
    PRIMARY KEY (application_id),
    CONSTRAINT fk_worker_surveys_application
        FOREIGN KEY (application_id) REFERENCES applications (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '근로자→일터 설문 (F25). 개별 응답은 고용주 비공개 (NF5) — 조회 차단은 애플리케이션 레벨';

CREATE TABLE employer_surveys (
    application_id   BIGINT   NOT NULL,
    would_hire_again BOOLEAN  NULL COMMENT 'NULL=스킵',
    skipped          BOOLEAN  NOT NULL DEFAULT FALSE,
    responded_at     DATETIME NULL,
    PRIMARY KEY (application_id),
    CONSTRAINT fk_employer_surveys_application
        FOREIGN KEY (application_id) REFERENCES applications (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '고용주→근로자 대칭 설문 (F27)';

CREATE TABLE workplace_metrics (
    business_id             BIGINT        NOT NULL,
    total_worked_count      INT           NOT NULL DEFAULT 0 COMMENT '분모 — 근무 인원 수',
    total_response_count    INT           NOT NULL DEFAULT 0,
    negative_response_count INT           NOT NULL DEFAULT 0,
    negative_rate           DECIMAL(5,4)  NULL COMMENT '계산값 캐시',
    last_calculated_at      DATETIME      NULL COMMENT '반영 지연 장치 적용 시점',
    is_displayable          BOOLEAN       NOT NULL DEFAULT FALSE COMMENT '최소 표본 기준 충족 여부',
    PRIMARY KEY (business_id),
    CONSTRAINT fk_workplace_metrics_business
        FOREIGN KEY (business_id) REFERENCES businesses (id) ON DELETE CASCADE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '일터 지표 집계 (F26). 배치가 갱신, 원자료 실시간 노출 금지';

-- ---------------------------------------------------------------------
-- 7. 알림 (F28~F29)
-- ---------------------------------------------------------------------

CREATE TABLE device_tokens (
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    user_id       BIGINT       NOT NULL,
    fcm_token     VARCHAR(255) NOT NULL,
    status        ENUM('ACTIVE','EXPIRED') NOT NULL DEFAULT 'ACTIVE',
    registered_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_device_tokens_fcm (fcm_token),
    CONSTRAINT fk_device_tokens_user
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    KEY idx_device_tokens_user_status (user_id, status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT 'FCM 디바이스 토큰 (F29)';

CREATE TABLE notifications (
    id           BIGINT      NOT NULL AUTO_INCREMENT,
    user_id      BIGINT      NOT NULL,
    type         VARCHAR(50) NOT NULL COMMENT 'WAITLIST_PROPOSAL, MATCH_CONFIRMED, POSTING_CANCELED 등 — 값 추가가 잦아 VARCHAR',
    payload_json JSON        NULL COMMENT '화면 이동에 필요한 참조 ID 등',
    is_read      BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_notifications_user
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    -- 미읽음 배지 + 목록 페이징 (F28)
    KEY idx_notifications_user_read_created (user_id, is_read, created_at DESC),
    -- SSE 재연결 시 Last-Event-ID 이후 유실분 재전송용
    KEY idx_notifications_user_id_desc (user_id, id DESC)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci
  COMMENT '인앱 알림 로그 (F28). 실시간 전송은 이벤트 버스/커넥션 계층 책임';
