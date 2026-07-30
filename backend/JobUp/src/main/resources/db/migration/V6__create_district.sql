-- =========================================
-- 행정구역 (district)
-- 관심지역 선택 UI에 제공하는 시군구 목록 (F08).
-- 데이터 출처: juso.go.kr 검색 API가 실제 반환한 코드 (2026 행정구역 개편 반영).
-- 임시 시드: 광주권 10개 — 법정구역 전체 자료(다운로드 승인 대기 중) 확보 시 추가 예정.
-- =========================================
CREATE TABLE district (
                          sigungu_code CHAR(5)     NOT NULL COMMENT '시군구 코드 5자리 (법정동코드 앞 5자리)',
                          sido         VARCHAR(20) NOT NULL COMMENT '시도명 (juso 표기 그대로)',
                          sigungu      VARCHAR(40) NOT NULL COMMENT '시군구명',
                          PRIMARY KEY (sigungu_code)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci
    COMMENT = '행정구역(시군구)';

INSERT INTO district (sigungu_code, sido, sigungu) VALUES
    ('29110', '전남광주통합특별시', '동구'),
    ('29140', '전남광주통합특별시', '서구'),
    ('29155', '전남광주통합특별시', '남구'),
    ('29170', '전남광주통합특별시', '북구'),
    ('29200', '전남광주통합특별시', '광산구'),
    ('46170', '전남광주통합특별시', '나주시'),
    ('46710', '전남광주통합특별시', '담양군'),
    ('46790', '전남광주통합특별시', '화순군'),
    ('46840', '전남광주통합특별시', '무안군'),
    ('46880', '전남광주통합특별시', '장성군');
