package com.ssafy.jobup.domain.ai.service;

import com.ssafy.jobup.domain.ai.repository.AiJobRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Slf4j
@Component
@RequiredArgsConstructor
public class AiJobCleanupScheduler {

    private final AiJobRepository aiJobRepository;

    @Value("${ai.queue.job-retention-hours:24}")
    private long retentionHours;

    @Transactional
    @Scheduled(cron = "${ai.queue.cleanup-cron:0 30 3 * * *}")
    public void removeExpiredJobs() {
        long deleted = aiJobRepository.deleteByCreatedAtBefore(
                LocalDateTime.now().minusHours(retentionHours)
        );
        if (deleted > 0) {
            log.info("Removed {} expired AI job records", deleted);
        }
    }
}
