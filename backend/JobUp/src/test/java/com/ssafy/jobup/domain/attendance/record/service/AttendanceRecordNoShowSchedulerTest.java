package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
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

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AttendanceRecordNoShowSchedulerTest {

    // application.properties와 동일: 노쇼 유예시간 1시간
    private static final Instant NOW = Instant.parse("2026-08-10T10:00:00Z");

    @Mock
    private AttendanceRecordRepository recordRepository;

    private AttendanceRecordNoShowScheduler scheduler;

    @BeforeEach
    void setUp() {
        Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
        scheduler = new AttendanceRecordNoShowScheduler(recordRepository, clock, 1L);
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - now에서 유예시간(1시간) 뺀 시각을 KST LocalDateTime으로 변환해 리포지토리에 전달한다")
    void markNoShowExpiredRecords_passesThresholdOneHourBeforeNow() {
        given(recordRepository.markNoShowForExpired(any())).willReturn(0);

        scheduler.markNoShowExpiredRecords();

        ArgumentCaptor<LocalDateTime> captor = ArgumentCaptor.forClass(LocalDateTime.class);
        verify(recordRepository).markNoShowForExpired(captor.capture());

        LocalDateTime expectedThreshold = KstInstantConverter.toLocalDateTime(NOW.minusSeconds(3600));
        assertThat(captor.getValue()).isEqualTo(expectedThreshold);
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - 처리 건수가 0이어도 예외 없이 끝난다")
    void markNoShowExpiredRecords_zeroMarked_doesNotThrow() {
        given(recordRepository.markNoShowForExpired(any())).willReturn(0);

        scheduler.markNoShowExpiredRecords();

        verify(recordRepository).markNoShowForExpired(any());
    }

    @Test
    @DisplayName("markNoShowExpiredRecords - 처리 건수가 1건 이상이어도 예외 없이 끝난다")
    void markNoShowExpiredRecords_someMarked_doesNotThrow() {
        given(recordRepository.markNoShowForExpired(any())).willReturn(3);

        scheduler.markNoShowExpiredRecords();

        verify(recordRepository).markNoShowForExpired(any());
    }
}
