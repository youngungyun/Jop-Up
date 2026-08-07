INSERT INTO member (id, role, name, status) VALUES
    (100, 'WORKER', '개발용구직자', 'ACTIVE'),
    (101, 'EMPLOYER', '개발용구인자', 'ACTIVE');

-- 근로자 지갑 및 신뢰 점수 레코드 삽입
INSERT INTO wallet (member_id, balance) VALUES
    (100, 0);
INSERT INTO trust_score (worker_id, score) VALUES (100, 50);

INSERT INTO oauth_account (member_id, provider, provider_user_id, email) VALUES
    (100, 'KAKAO', 'dev-worker-100', 'dev.worker@example.com'),
    (101, 'KAKAO', 'dev-employer-101', 'dev.employer@example.com');