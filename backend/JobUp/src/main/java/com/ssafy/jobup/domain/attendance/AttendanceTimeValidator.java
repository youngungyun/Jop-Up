package com.ssafy.jobup.domain.attendance;

import com.ssafy.jobup.domain.attendance.exception.InvalidAttendanceTimeException;
import com.ssafy.jobup.global.util.KstInstantConverter;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;

@Component
public class AttendanceTimeValidator {

    private final Duration checkInValidDuration;
    private final Duration checkOutValidDuration;

    public AttendanceTimeValidator(
            @Value("${attendance.check-in.before}") Long before,
            @Value("${attendance.check-out.after}") Long after
    ) {
        checkInValidDuration = Duration.ofHours(before);
        checkOutValidDuration = Duration.ofHours(after);
    }

    public void isValidCheckIn(LocalDateTime workStartTime, Instant checkInInstant) throws
            InvalidAttendanceTimeException {
        Instant scheduledStart = KstInstantConverter.toInstant(workStartTime);
        Instant validInstant = scheduledStart.minus(checkInValidDuration);

        if (validInstant.isAfter(checkInInstant)) {
            throw new InvalidAttendanceTimeException("아직 출근할 수 없습니다.");
        }
    }

    public void isValidCheckOut(LocalDateTime workEndTime, Instant checkOutInstant) throws
            InvalidAttendanceTimeException {
        Instant scheduledEnd = KstInstantConverter.toInstant(workEndTime);
        Instant validInstant = scheduledEnd.plus(checkOutValidDuration);

        if (validInstant.isBefore(checkOutInstant)) {
            throw new InvalidAttendanceTimeException("이미 퇴근이 종료되었습니다.");
        }
    }
}
