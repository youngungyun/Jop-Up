CREATE TABLE profile_introduction (
    id BIGINT NOT NULL AUTO_INCREMENT,
    member_id BIGINT NOT NULL UNIQUE,
    introduction TEXT,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_profile_introduction_member
        FOREIGN KEY (member_id) REFERENCES member (id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '자기소개';

CREATE TABLE certification (
    id BIGINT NOT NULL AUTO_INCREMENT,
    name VARCHAR(50) NOT NULL UNIQUE COMMENT '자격증 이름',
    PRIMARY KEY (id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '자격증';

CREATE TABLE profile_certification (
    id BIGINT NOT NULL AUTO_INCREMENT,
    member_id BIGINT NOT NULL,
    certification_id BIGINT NOT NULL,
    verify_status VARCHAR (30) NOT NULL DEFAULT 'PENDING' COMMENT '진위 검증 상태',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_profile_certification_member
        FOREIGN KEY (member_id) REFERENCES member (id),
    CONSTRAINT fk_profile_certification_certification
        FOREIGN KEY (certification_id) REFERENCES certification (id),
    CONSTRAINT uq_profile_certification
        UNIQUE (member_id, certification_id),
    CONSTRAINT ck_verify_status
        CHECK (verify_status IN ('PENDING', 'VERIFIED', 'REJECTED'))
) ENGINE = InnoDB
 DEFAULT CHARSET = utf8mb4
 COLLATE = utf8mb4_unicode_ci
    COMMENT = '멤버-자격증 중간 테이블';

CREATE TABLE profile_experience (
    id BIGINT NOT NULL AUTO_INCREMENT,
    member_id BIGINT NOT NULL,
    details VARCHAR(100) NOT NULL COMMENT '업무 내용',
    work_month INT NOT NULL COMMENT '업무 월수',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_profile_experience_member
        FOREIGN KEY (member_id) REFERENCES member (id)
) ENGINE = InnoDB
 DEFAULT CHARSET = utf8mb4
 COLLATE = utf8mb4_unicode_ci
COMMENT = '업무 경력';

CREATE TABLE work_condition (
    id BIGINT NOT NULL AUTO_INCREMENT,
    code VARCHAR(50) NOT NULL UNIQUE COMMENT '근무 조건 코드',
    details VARCHAR(50) NOT NULL,

    PRIMARY KEY (id)
) ENGINE = InnoDB
 DEFAULT CHARSET = utf8mb4
 COLLATE = utf8mb4_unicode_ci
COMMENT = '근무 조건 (서서 하는 일, 무거운 짐 나르기, 손님 응대 등)';

CREATE TABLE prefer_work_condition (
    id BIGINT NOT NULL AUTO_INCREMENT,
    member_id BIGINT NOT NULL,
    work_condition_id BIGINT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_prefer_work_condition_member
        FOREIGN KEY (member_id) REFERENCES member(id),
    CONSTRAINT fk_prefer_work_condition_work_condition
        FOREIGN KEY (work_condition_id) REFERENCES work_condition (id),
    CONSTRAINT uq_prefer_work_condition
        UNIQUE (member_id, work_condition_id)
) ENGINE = InnoDB
 DEFAULT CHARSET = utf8mb4
 COLLATE = utf8mb4_unicode_ci
COMMENT = '멤버와 근무 조건 중간 테이블';

CREATE TABLE work_time (
    id BIGINT NOT NULL AUTO_INCREMENT,
    code VARCHAR (50) NOT NULL UNIQUE COMMENT '업무 시간 코드',
    details VARCHAR (50) NOT NULL,
    sort_order INT NOT NULL DEFAULT 0 COMMENT '정렬 순서 맞추기 위한 컬럼',
    day_type VARCHAR(20) NOT NULL COMMENT '요일 구분 (평일/토요일/일요일)',
    start_time TIME NOT NULL COMMENT '시간대의 시작 시간(하루 전체면 00:00)',
    end_time TIME NOT NULL COMMENT '시간대의 끝 시간(하루 전체면 23:59:59). 엔티티가 LocalTime이라 24:00은 쓸 수 없다',
    PRIMARY KEY (id),
    CONSTRAINT ck_day_type
        CHECK (day_type IN ('WEEKDAY', 'SATURDAY', 'SUNDAY')),
    CONSTRAINT ck_work_time_start_range
        CHECK (start_time >= '00:00:00' AND start_time < '24:00:00'),
    CONSTRAINT ck_work_time_end_range
        CHECK (end_time >= '00:00:00' AND end_time < '24:00:00')
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
COMMENT = '업무 시간대 (평일 오전, 토요일 오전, 일요일 등)';

CREATE TABLE prefer_work_time (
    id BIGINT NOT NULL AUTO_INCREMENT,
    member_id BIGINT NOT NULL,
    work_time_id BIGINT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_prefer_work_time_member
      FOREIGN KEY (member_id) REFERENCES member(id),
    CONSTRAINT fk_prefer_work_time_work_time
      FOREIGN KEY (work_time_id) REFERENCES work_time (id),
    CONSTRAINT uq_prefer_work_time
          UNIQUE (member_id, work_time_id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '멤버와 업무 시간대 중간 테이블';