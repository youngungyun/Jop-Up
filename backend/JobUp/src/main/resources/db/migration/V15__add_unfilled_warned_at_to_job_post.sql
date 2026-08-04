-- 미충원 경고(알림 이벤트 ③) 발송 시각. NULL = 아직 미발송.
-- 스케줄러가 주기적으로 도는 동안 같은 공고에 경고를 반복 발송하지 않기 위한 기록.
ALTER TABLE job_post
    ADD COLUMN unfilled_warned_at DATETIME(6) NULL;
