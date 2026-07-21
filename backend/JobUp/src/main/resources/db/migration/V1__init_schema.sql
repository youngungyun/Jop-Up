-- =========================================
-- JobUp 초기 스키마
-- 공통 규약: InnoDB / utf8mb4 / DATETIME
-- =========================================

-- =========================================
-- 회원 (member)
-- =========================================
CREATE TABLE member (
                        id         BIGINT       NOT NULL AUTO_INCREMENT,
                        role       VARCHAR(10)  NOT NULL                  COMMENT 'WORKER 또는 EMPLOYER',
                        phone      VARCHAR(20)  NOT NULL                  COMMENT '휴대폰 번호',
                        name       VARCHAR(100) NOT NULL                  COMMENT '이름',
                        status     VARCHAR(10)  NOT NULL DEFAULT 'ACTIVE' COMMENT 'ACTIVE 또는 SUSPENDED',
                        created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
                        updated_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                        PRIMARY KEY (id),
                        CONSTRAINT uk_member_phone UNIQUE (phone),
                        CONSTRAINT ck_member_role
                            CHECK (role IN ('WORKER', 'EMPLOYER')),
                        CONSTRAINT ck_member_status
                            CHECK (status IN ('ACTIVE', 'SUSPENDED'))
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '회원';

-- =========================================
-- 소셜 로그인 계정 (oauth_account)
-- =========================================
CREATE TABLE oauth_account (
                               id               BIGINT       NOT NULL AUTO_INCREMENT,
                               member_id        BIGINT       NOT NULL COMMENT 'FK -> member.id',
                               provider         VARCHAR(15)  NOT NULL COMMENT 'KAKAO 또는 NAVER',
                               provider_user_id VARCHAR(255) NOT NULL COMMENT 'Provider의 사용자 식별 아이디',
                               email            VARCHAR(100) NOT NULL,
                               connected_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
                               PRIMARY KEY (id),
                               CONSTRAINT fk_oauth_account_member
                                   FOREIGN KEY (member_id) REFERENCES member (id),
                               CONSTRAINT uk_oauth_account_provider_user
                                   UNIQUE (provider, provider_user_id),
                               CONSTRAINT ck_oauth_account_provider
                                   CHECK (provider IN ('KAKAO', 'NAVER')),
                               INDEX idx_oauth_account_member (member_id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '소셜 로그인 계정';

-- =========================================
-- 리프레시 토큰 (member_refresh_token)
-- =========================================
CREATE TABLE member_refresh_token (
                                      id         BIGINT       NOT NULL AUTO_INCREMENT,
                                      member_id  BIGINT       NOT NULL COMMENT 'FK -> member.id',
                                      token_hash VARCHAR(255) NOT NULL COMMENT '해싱된 리프레시 토큰',
                                      issued_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
                                      expires_at DATETIME     NOT NULL,
                                      revoked_at DATETIME     NULL DEFAULT NULL COMMENT '기본 NULL, 토큰 파기 시 파기 일시',
                                      PRIMARY KEY (id),
                                      CONSTRAINT fk_member_refresh_token_member
                                          FOREIGN KEY (member_id) REFERENCES member (id),
                                      CONSTRAINT uk_member_refresh_token_hash
                                          UNIQUE (token_hash),
                                      INDEX idx_member_refresh_token_member (member_id, expires_at)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '리프레시 토큰';

-- =========================================
-- 공고 (job_post)
-- =========================================
CREATE TABLE job_post (
                          id                   BIGINT       NOT NULL AUTO_INCREMENT,
                          employer_id          BIGINT       NOT NULL                COMMENT '작성자(구인자) FK -> member.id, role=EMPLOYER',
                          title                VARCHAR(100) NOT NULL                COMMENT '공고 제목',
                          description          TEXT         NULL                    COMMENT '추가 설명',
    -- 근로 일시
                          work_start_at        DATETIME     NOT NULL                COMMENT '근로 시작 일시',
                          work_end_at          DATETIME     NOT NULL                COMMENT '근로 종료 일시',
    -- 급여
                          pay                  INT          NOT NULL                COMMENT '1인이 근로를 모두 마쳤을 때 받는 총액(원)',
    -- 위치
                          address_base         VARCHAR(255) NOT NULL                COMMENT '기본 주소(도로명)',
                          address_detail       VARCHAR(255) NULL                    COMMENT '상세 주소(동·호수·층)',
                          bcode                CHAR(10)     NOT NULL                COMMENT '법정동 코드 10자리 (읍면동 단위 확장 대비 보관, 현재 미사용)',
                          sigungu_code         CHAR(5)      NOT NULL                COMMENT '시군구 코드 5자리 (필터용, 주소 API가 별도 제공)',
                          sido                 VARCHAR(20)  NOT NULL                COMMENT '시도 표시용',
                          sigungu              VARCHAR(40)  NOT NULL                COMMENT '시군구 표시용',
    -- 모집
                          recruit_count        INT          NOT NULL                COMMENT '총 정원 (변하지 않음)',
                          filled_count         INT          NOT NULL DEFAULT 0      COMMENT '확정된 인원 수 (남은 자리 = recruit_count - filled_count)',
                          application_deadline DATETIME     NOT NULL                COMMENT '지원 마감 일시',
                          status               VARCHAR(20)  NOT NULL DEFAULT 'OPEN' COMMENT 'OPEN / CLOSED / CANCELED / COMPLETED (취소는 삭제 대신 상태 전환)',
                          created_at           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
                          updated_at           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                          PRIMARY KEY (id),
                          CONSTRAINT fk_job_post_employer
                              FOREIGN KEY (employer_id) REFERENCES member (id),
                          CONSTRAINT ck_job_post_recruit_count
                              CHECK (recruit_count >= 1),
                          CONSTRAINT ck_job_post_pay
                              CHECK (pay >= 0),
                          CONSTRAINT ck_job_post_work_period
                              CHECK (work_end_at > work_start_at),
                          CONSTRAINT ck_job_post_deadline
                              CHECK (application_deadline <= work_start_at),
                          CONSTRAINT ck_job_post_filled_count
                              CHECK (filled_count >= 0 AND filled_count <= recruit_count),
                          CONSTRAINT ck_job_post_status
                              CHECK (status IN ('OPEN', 'CLOSED', 'CANCELED', 'COMPLETED'))
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '공고';