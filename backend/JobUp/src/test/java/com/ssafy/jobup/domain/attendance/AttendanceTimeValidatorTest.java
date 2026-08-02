package com.ssafy.jobup.domain.attendance;

import com.ssafy.jobup.domain.attendance.exception.InvalidAttendanceTimeException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class AttendanceTimeValidatorTest {

    // 근무 시작 2026-08-10T09:00 KST == 2026-08-10T00:00:00Z
    private static final LocalDateTime WORK_START_AT = LocalDateTime.of(2026, 8, 10, 9, 0);
    // 근무 종료 2026-08-10T18:00 KST == 2026-08-10T09:00:00Z
    private static final LocalDateTime WORK_END_AT = LocalDateTime.of(2026, 8, 10, 18, 0);

    // application.properties와 동일: 출근은 1시간 전부터, 퇴근은 2시간 후까지 허용
    private final AttendanceTimeValidator validator = new AttendanceTimeValidator(1L, 2L);

    @Test
    @DisplayName("isValidCheckIn - 허용 구간(근무 시작 1시간 전) 이후면 예외를 던지지 않는다")
    void isValidCheckIn_withinWindow_doesNotThrow() {
        Instant checkInInstant = Instant.parse("2026-08-09T23:30:00Z");

        assertThatCode(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckIn - 허용 구간 경계(근무 시작 정확히 1시간 전)에서는 예외를 던지지 않는다")
    void isValidCheckIn_exactlyAtBoundary_doesNotThrow() {
        Instant checkInInstant = Instant.parse("2026-08-09T23:00:00Z");

        assertThatCode(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckIn - 허용 구간보다 이르면 InvalidAttendanceTimeException을 던진다")
    void isValidCheckIn_beforeWindow_throwsInvalidAttendanceTimeException() {
        Instant checkInInstant = Instant.parse("2026-08-09T22:59:59Z");

        assertThatThrownBy(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .isInstanceOf(InvalidAttendanceTimeException.class);
    }

    @Test
    @DisplayName("isValidCheckIn - 근무 시작 시각보다 한참 늦어도 예외를 던지지 않는다 (늦은 출근은 노쇼로 별도 처리)")
    void isValidCheckIn_longAfterWorkStart_doesNotThrow() {
        Instant checkInInstant = Instant.parse("2026-08-10T05:00:00Z");

        assertThatCode(() -> validator.isValidCheckIn(WORK_START_AT, checkInInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckOut - 허용 구간(근무 종료 2시간 후) 이전이면 예외를 던지지 않는다")
    void isValidCheckOut_withinWindow_doesNotThrow() {
        Instant checkOutInstant = Instant.parse("2026-08-10T10:30:00Z");

        assertThatCode(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckOut - 허용 구간 경계(근무 종료 정확히 2시간 후)에서는 예외를 던지지 않는다")
    void isValidCheckOut_exactlyAtBoundary_doesNotThrow() {
        Instant checkOutInstant = Instant.parse("2026-08-10T11:00:00Z");

        assertThatCode(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .doesNotThrowAnyException();
    }

    @Test
    @DisplayName("isValidCheckOut - 허용 구간보다 늦으면 InvalidAttendanceTimeException을 던진다")
    void isValidCheckOut_afterWindow_throwsInvalidAttendanceTimeException() {
        Instant checkOutInstant = Instant.parse("2026-08-10T11:00:01Z");

        assertThatThrownBy(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .isInstanceOf(InvalidAttendanceTimeException.class);
    }

    @Test
    @DisplayName("isValidCheckOut - 근무 종료보다 한참 이르러도 예외를 던지지 않는다 (조기 퇴근 제한은 다른 규칙 소관)")
    void isValidCheckOut_longBeforeWorkEnd_doesNotThrow() {
        Instant checkOutInstant = Instant.parse("2026-08-10T00:30:00Z");

        assertThatCode(() -> validator.isValidCheckOut(WORK_END_AT, checkOutInstant))
                .doesNotThrowAnyException();
    }
}
