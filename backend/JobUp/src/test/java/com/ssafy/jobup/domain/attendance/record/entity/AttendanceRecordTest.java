package com.ssafy.jobup.domain.attendance.record.entity;

import com.ssafy.jobup.domain.attendance.exception.AttendanceAlreadyCompletedException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNoShowException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNotCheckedInException;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class AttendanceRecordTest {

    private static final Instant T1 = Instant.parse("2026-08-10T00:00:00Z");
    private static final Instant T2 = Instant.parse("2026-08-10T09:30:00Z");

    private AttendanceRecord newRecord() {
        JobPost jobPost = AttendanceFixtures.jobPost(1L, 10L);
        Member worker = AttendanceFixtures.member(100L);
        return AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
    }

    @Test
    @DisplayName("checkIn - NOT_STARTED면 체크인 시각과 IN_PROGRESS 상태로 전이한다")
    void checkIn_notStarted_transitionsToInProgress() {
        AttendanceRecord record = newRecord();

        AttendanceRecord result = record.checkIn(T1);

        assertThat(result).isSameAs(record);
        assertThat(record.getCheckInAt()).isEqualTo(T1);
        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.IN_PROGRESS);
    }

    @Test
    @DisplayName("checkIn - 이미 체크인된 상태에서 다시 호출하면 최초 체크인 시각을 유지한 채 조용히 반환한다")
    void checkIn_alreadyCheckedIn_keepsFirstCheckInAt() {
        AttendanceRecord record = newRecord();
        record.checkIn(T1);

        AttendanceRecord result = record.checkIn(T2);

        assertThat(result).isSameAs(record);
        assertThat(record.getCheckInAt()).isEqualTo(T1);
        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.IN_PROGRESS);
    }

    @Test
    @DisplayName("checkIn - COMPLETED 상태면 AttendanceAlreadyCompletedException을 던진다")
    void checkIn_completed_throwsAttendanceAlreadyCompletedException() {
        AttendanceRecord record = newRecord();
        record.checkIn(T1);
        record.checkOut(T2);

        assertThatThrownBy(() -> record.checkIn(T2))
                .isInstanceOf(AttendanceAlreadyCompletedException.class);
    }

    @Test
    @DisplayName("checkIn - NO_SHOW 상태면 AttendanceNoShowException을 던진다")
    void checkIn_noShow_throwsAttendanceNoShowException() {
        AttendanceRecord record = newRecord();
        record.markNoShow();

        assertThatThrownBy(() -> record.checkIn(T1))
                .isInstanceOf(AttendanceNoShowException.class);
    }

    @Test
    @DisplayName("checkOut - IN_PROGRESS면 체크아웃 시각과 COMPLETED 상태로 전이한다")
    void checkOut_inProgress_transitionsToCompleted() {
        AttendanceRecord record = newRecord();
        record.checkIn(T1);

        AttendanceRecord result = record.checkOut(T2);

        assertThat(result).isSameAs(record);
        assertThat(record.getCheckOutAt()).isEqualTo(T2);
        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.COMPLETED);
    }

    @Test
    @DisplayName("checkOut - 이미 체크아웃된 상태에서 다시 호출하면 최초 체크아웃 시각을 유지한 채 조용히 반환한다")
    void checkOut_alreadyCheckedOut_keepsFirstCheckOutAt() {
        AttendanceRecord record = newRecord();
        record.checkIn(T1);
        record.checkOut(T2);
        Instant firstCheckOutAt = record.getCheckOutAt();

        AttendanceRecord result = record.checkOut(T1);

        assertThat(result).isSameAs(record);
        assertThat(record.getCheckOutAt()).isEqualTo(firstCheckOutAt);
        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.COMPLETED);
    }

    @Test
    @DisplayName("checkOut - NOT_STARTED 상태(출근 전)면 AttendanceNotCheckedInException을 던진다")
    void checkOut_notStarted_throwsAttendanceNotCheckedInException() {
        AttendanceRecord record = newRecord();

        assertThatThrownBy(() -> record.checkOut(T1))
                .isInstanceOf(AttendanceNotCheckedInException.class);
    }

    @Test
    @DisplayName("checkOut - NO_SHOW 상태면 AttendanceNoShowException을 던진다")
    void checkOut_noShow_throwsAttendanceNoShowException() {
        AttendanceRecord record = newRecord();
        record.markNoShow();

        assertThatThrownBy(() -> record.checkOut(T1))
                .isInstanceOf(AttendanceNoShowException.class);
    }

    @Test
    @DisplayName("markNoShow - 상태를 NO_SHOW로 바꾼다")
    void markNoShow_setsStatusToNoShow() {
        AttendanceRecord record = newRecord();

        record.markNoShow();

        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.NO_SHOW);
    }
}
