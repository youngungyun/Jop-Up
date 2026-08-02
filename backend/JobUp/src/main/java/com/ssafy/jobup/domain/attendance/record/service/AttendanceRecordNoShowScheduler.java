package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.global.util.KstInstantConverter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

/**
 * 노쇼 처리를 위한 스케쥴러 클래스
 */
@Component
@Slf4j
public class AttendanceRecordNoShowScheduler {
    private final AttendanceRecordRepository recordRepository;
    private final Clock clock;
    private final Duration noShowGraceDuration;

    public AttendanceRecordNoShowScheduler(
            AttendanceRecordRepository recordRepository,
            Clock clock,
            @Value("${attendance.no-show.after}") Long noShowHours
    ) {
        this.recordRepository = recordRepository;
        this.clock = clock;
        noShowGraceDuration = Duration.ofHours(noShowHours);
    }

    /**
     * 매 분 00초마다 노쇼 처리
     */
    @Scheduled(cron = "0 * * * * *", zone = "Asia/Seoul")
    @Transactional
    public void markNoShowExpiredRecords() {
        Instant threshold = clock.instant().minus(noShowGraceDuration);
        int noShow = recordRepository.markNoShowForExpired(KstInstantConverter.toLocalDateTime(threshold));

        if (noShow > 0) {
            log.info("{}명 노쇼 처리", noShow);
        }
    }
}
