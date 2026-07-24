package com.ssafy.jobup.domain.jobpost.service;

import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

/**
 * 모집 마감기한이 지난 공고를 자동으로 마감한다.
 * 구인자가 직접 마감하는 기능은 두지 않는다. 공고 등록 시 정한 마감기한이 유일한 기준이다.
 * 주의: 이 스케줄러는 "표시용 상태를 따라잡는" 역할이다. 신청 API가 생기면
 * 마감 여부는 스케줄러에 기대지 말고 신청 트랜잭션 안에서 직접 검증해야 한다
 * (스케줄러 주기 사이에 마감기한이 지난 공고가 잠시 OPEN으로 남기 때문).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class JobPostCloseScheduler {

    private final JobPostRepository jobPostRepository;

    @Scheduled(fixedDelay = 60_000)
    @Transactional
    public void closeExpiredJobPosts() {
        int closed = jobPostRepository.closeExpired(LocalDateTime.now());
        if (closed > 0) {
            log.info("모집 마감기한이 지난 공고 {}건을 마감 처리했습니다.", closed);
        }
    }
}
