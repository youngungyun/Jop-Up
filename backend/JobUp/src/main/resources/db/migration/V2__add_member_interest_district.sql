-- =========================================
-- 관심 행정구역 (member_interest_district)
-- 근로자가 선택한 다중 관심 시군구.
-- 단일 행정구역 탐색의 경계 문제(인접 구 공고가 안 보임) 해결용.
-- =========================================
CREATE TABLE member_interest_district (
                                          id           BIGINT      NOT NULL AUTO_INCREMENT,
                                          member_id    BIGINT      NOT NULL COMMENT 'FK -> member.id, 관심 구역을 등록한 근로자',
                                          sigungu_code CHAR(5)     NOT NULL COMMENT '시군구 코드 5자리 (job_post.sigungu_code와 값으로 매칭)',
                                          sido         VARCHAR(20) NOT NULL COMMENT '시도 표시용',
                                          sigungu      VARCHAR(40) NOT NULL COMMENT '시군구 표시용',
                                          created_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
                                          PRIMARY KEY (id),
                                          CONSTRAINT fk_member_interest_district_member
                                              FOREIGN KEY (member_id) REFERENCES member (id),
                                          CONSTRAINT uk_member_interest_district_member_sigungu
                                              UNIQUE (member_id, sigungu_code)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '회원 관심 행정구역';
