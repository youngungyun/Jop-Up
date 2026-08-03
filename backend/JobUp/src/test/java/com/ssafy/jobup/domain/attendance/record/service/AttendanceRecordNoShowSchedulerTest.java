package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.trust.entity.EventType;
import com.ssafy.jobup.domain.trust.service.TrustPenaltyService;
import com.ssafy.jobup.global.util.KstInstantConverter;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AttendanceRecordNoShowSchedulerTest {

    // application.properties와 동일: 노쇼 유예시간 1시간
    private static final Instant NOW = Instant.parse("2026-08-10T10:00:00Z");

    @Mock
    private AttendanceRecordRepository recordRepository;

    @Mock
    private TrustPenaltyService trustPenaltyService;

    private AttendanceRecordNoShowScheduler scheduler;

    @BeforeEach
    void setUp() {
        Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
        scheduler = new AttendanceRecordNoShowScheduler(recordRepository, trustPenaltyService, clock, 1L);
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - now에서 유예시간(1시간) 뺀 시각을 KST LocalDateTime으로 변환해 리포지토리에 전달한다")
    void markNoShowExpiredRecords_passesThresholdOneHourBeforeNow() {
        given(recordRepository.findExpiredNotStarted(any())).willReturn(List.of());

        scheduler.markNoShowExpiredRecords();

        ArgumentCaptor<LocalDateTime> captor = ArgumentCaptor.forClass(LocalDateTime.class);
        verify(recordRepository).findExpiredNotStarted(captor.capture());

        LocalDateTime expectedThreshold = KstInstantConverter.toLocalDateTime(NOW.minusSeconds(3600));
        assertThat(captor.getValue()).isEqualTo(expectedThreshold);
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - 대상이 없으면 페널티를 기록하지 않는다")
    void markNoShowExpiredRecords_noTargets_doesNotRecordPenalty() {
        given(recordRepository.findExpiredNotStarted(any())).willReturn(List.of());

        scheduler.markNoShowExpiredRecords();

        verify(trustPenaltyService, never()).recordPenalty(any(), any(), any());
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - 대상 record를 NO_SHOW 상태로 바꾼다")
    void markNoShowExpiredRecords_marksTargetsAsNoShow() {
        AttendanceRecord record1 = expiredRecord(1L, 10L, 100L);
        AttendanceRecord record2 = expiredRecord(2L, 20L, 200L);
        given(recordRepository.findExpiredNotStarted(any())).willReturn(List.of(record1, record2));

        scheduler.markNoShowExpiredRecords();

        assertThat(record1.getStatus()).isEqualTo(AttendanceStatus.NO_SHOW);
        assertThat(record2.getStatus()).isEqualTo(AttendanceStatus.NO_SHOW);
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - 대상별로 (workerId, jobPostId, NO_SHOW) 페널티를 기록한다")
    void markNoShowExpiredRecords_recordsPenaltyPerTarget() {
        AttendanceRecord record1 = expiredRecord(1L, 10L, 100L);
        AttendanceRecord record2 = expiredRecord(2L, 20L, 200L);
        given(recordRepository.findExpiredNotStarted(any())).willReturn(List.of(record1, record2));

        scheduler.markNoShowExpiredRecords();

        verify(trustPenaltyService).recordPenalty(10L, 100L, EventType.NO_SHOW);
        verify(trustPenaltyService).recordPenalty(20L, 200L, EventType.NO_SHOW);
    }

    /**
     * 근무 시작(NOW 기준 2시간 전)이 지나도록 출근하지 않은 NOT_STARTED record
     */
    private AttendanceRecord expiredRecord(Long recordId, Long workerId, Long jobPostId) {
        var workStartAt = KstInstantConverter.toLocalDateTime(NOW.minusSeconds(7200));
        var jobPost = AttendanceFixtures.jobPost(jobPostId, 999L, workStartAt, workStartAt.plusHours(4));
        var worker = AttendanceFixtures.member(workerId);
        return AttendanceFixtures.attendanceRecord(recordId, jobPost, worker);
    }
}
