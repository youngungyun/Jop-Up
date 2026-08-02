package com.ssafy.jobup.domain.application.service;

import com.ssafy.jobup.domain.application.entity.Application;
import com.ssafy.jobup.domain.application.entity.ApplicationStatus;
import com.ssafy.jobup.domain.application.repository.ApplicationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.List;

/** 수락 마감이 지난 승계 제안을 걷어 릴레이를 잇는다 (JobPostCloseScheduler와 같은 패턴). */
@Component
@RequiredArgsConstructor
public class SuccessionOfferExpiryScheduler {

    private final ApplicationRepository applicationRepository;
    private final SuccessionService successionService;

    @Scheduled(fixedDelay = 30_000)
    public void expireOverdueOffers() {
        LocalDateTime now = LocalDateTime.now().truncatedTo(ChronoUnit.MICROS);
        List<Application> overdue = applicationRepository
                .findByStatusAndOfferExpiresAtLessThanEqual(ApplicationStatus.OFFERED, now);
        for (Application offer : overdue) {
            // 건별 트랜잭션 — 하나가 실패해도 나머지 릴레이는 계속
            successionService.expireAndRelay(offer.getId(), offer.getJobPostId(), now);
        }
    }
}
