-- 상호 평가 설문 발송 시각. NULL = 아직 발송 안 함.
-- 퇴근 완료 후 지연 시간이 지난 근무 기록을 스케줄러가 골라 설문을 발송할 때 기록한다.
-- 같은 근무에 설문을 중복 발송하지 않기 위한 표시이자, 응답 유효기간(24h) 만료 판정의 기준 시각이다.
ALTER TABLE attendance_record
    ADD COLUMN survey_requested_at DATETIME(6) NULL;
