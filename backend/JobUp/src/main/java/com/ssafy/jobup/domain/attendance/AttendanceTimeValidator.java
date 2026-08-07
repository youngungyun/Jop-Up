package com.ssafy.jobup.domain.attendance;

import org.springframework.stereotype.Component;

import java.time.Instant;
import java.time.LocalDateTime;

/**
 * 출/퇴근 인증 시각 검증기.
 * <p>
 * 요구사항에 따라 출근·퇴근 QR 인증에는 시간 제한을 두지 않는다. 근무 시작 전이든
 * 종료 후 한참 뒤든 언제 찍어도 인증을 허용한다. 호출부(AttendanceRecordService)의
 * 흐름과 시그니처를 그대로 두기 위해 검증기 자체는 남기되, 어떤 시각도 막지 않는다.
 * <p>
 * 참고: 출근하지 않은 근무의 노쇼 처리는 이 검증기가 아니라 별도 스케줄러
 * (attendance.no-show.after) 소관이므로 이 변경의 영향을 받지 않는다.
 */
@Component
public class AttendanceTimeValidator {

    /** 시간 제한 없음 — 어떤 시각에 찍어도 통과한다. */
    public void isValidCheckIn(LocalDateTime workStartTime, Instant checkInInstant) {
    }

    /** 시간 제한 없음 — 어떤 시각에 찍어도 통과한다. */
    public void isValidCheckOut(LocalDateTime workEndTime, Instant checkOutInstant) {
    }
}
