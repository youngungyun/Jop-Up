-- 공고 신청 최소 신뢰 점수 (F04·F10).
-- 구인자가 공고 등록 시 선택 입력하며, NULL이면 신뢰 점수 제한이 없다.
-- 구직자 신청 시 이 값 이상인 사람만 신청할 수 있다(신뢰 점수 범위 0-100).
ALTER TABLE job_post
    ADD COLUMN min_trust_score INT NULL COMMENT '신청 가능한 최소 신뢰 점수 (0-100). NULL이면 제한 없음';

ALTER TABLE job_post
    ADD CONSTRAINT ck_job_post_min_trust_score
        CHECK (min_trust_score IS NULL OR min_trust_score BETWEEN 0 AND 100);
