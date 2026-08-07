package com.ssafy.jobup.domain.attendance;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThatCode;

class AttendanceTimeValidatorTest {

    // 근무 시작 2026-08-10T09:00 KST == 2026-08-10T00:00:00Z
    private static final LocalDateTime WORK_START_AT = LocalDateTime.of(2026, 8, 10, 9, 0);
    // 근무 종료 2026-08-10T18:00 KST == 2026-08-10T09:00:00Z
    private static final LocalDateTime WORK_END_AT = LocalDateTime.of(2026, 8, 10, 18, 0);

    private final AttendanceTimeValidator validator = new AttendanceTimeValidator();

    @Test
    @DisplayName("isValidCheckIn - 근무 시작보다 한참 일러도 예외를 던지지 않는다 (출근 시간 제한 없음)")
    void isValidCheckIn_longBeforeWorkStart_doesNotThrow() {
        Instant checkInInstant = Instant.parse("2026-08-09T00:00:00Z");

        assertThatCode(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckIn - 근무 시작보다 한참 늦어도 예외를 던지지 않는다 (늦은 출근은 노쇼로 별도 처리)")
    void isValidCheckIn_longAfterWorkStart_doesNotThrow() {
        Instant checkInInstant = Instant.parse("2026-08-10T05:00:00Z");

        assertThatCode(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckOut - 근무 종료보다 한참 이르러도 예외를 던지지 않는다 (퇴근 시간 제한 없음)")
    void isValidCheckOut_longBeforeWorkEnd_doesNotThrow() {
        Instant checkOutInstant = Instant.parse("2026-08-10T00:30:00Z");

        assertThatCode(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckOut - 근무 종료보다 한참 늦어도 예외를 던지지 않는다 (퇴근 시간 제한 없음)")
    void isValidCheckOut_longAfterWorkEnd_doesNotThrow() {
        Instant checkOutInstant = Instant.parse("2026-08-11T00:00:00Z");

        assertThatCode(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .doesNotThrowAnyException();
    }
}
