package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.trust.entity.EventType;
import com.ssafy.jobup.domain.trust.service.TrustPenaltyService;
import com.ssafy.jobup.global.util.KstInstantConverter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;

/**
 * 노쇼 처리를 위한 스케쥴러 클래스
 */
@Component
@Slf4j
public class AttendanceRecordNoShowScheduler {

    private final AttendanceRecordRepository recordRepository;
    private final TrustPenaltyService trustPenaltyService;
    private final Clock clock;
    private final Duration noShowGraceDuration;

    public AttendanceRecordNoShowScheduler(
            AttendanceRecordRepository recordRepository,
            TrustPenaltyService trustPenaltyService,
            Clock clock,
            @Value("${attendance.no-show.after}") Long noShowHours
    ) {
        this.recordRepository = recordRepository;
        this.trustPenaltyService = trustPenaltyService;
        this.clock = clock;
        noShowGraceDuration = Duration.ofHours(noShowHours);
    }

    @Scheduled(cron = "0 * * * * *", zone = "Asia/Seoul")
    @Transactional
    public void markNoShowExpiredRecords() {
        var threshold = clock.instant().minus(noShowGraceDuration);

        List<AttendanceRecord> targets = recordRepository.findExpiredNotStarted(
                KstInstantConverter.toLocalDateTime(threshold));

        if (targets.isEmpty()) {
            return;
        }

        targets.forEach((record) -> {
            record.markNoShow();
            trustPenaltyService.recordPenalty(
                    record.getWorker().getId(),
                    record.getJobPost().getId(),
                    EventType.NO_SHOW
            );
        });
        log.info("{}명 노쇼 처리", targets.size());
    }
}
