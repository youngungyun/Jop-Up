package com.ssafy.jobup.domain.jobpost.service;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;

/**
 * 마감이 임박했는데 정원이 안 찬 공고를 구인자에게 경고한다 (알림 이벤트 ③).
 * warned_at 기록으로 공고당 1회만 발송한다 — 스케줄러가 주기적으로 돌아도 반복되지 않는다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class JobPostUnfilledWarningScheduler {

    /** 경고 시점 — 마감 2시간 전 (팀 결정 26.08.03). */
    private static final Duration WARNING_WINDOW = Duration.ofHours(2);

    private final JobPostRepository jobPostRepository;
    private final NotificationSender notificationSender;

    @Scheduled(fixedDelay = 60_000)
    @Transactional
    public void warnUnfilledJobPosts() {
        LocalDateTime now = LocalDateTime.now();
        List<JobPost> targets =
                jobPostRepository.findUnfilledWarningTargets(now, now.plus(WARNING_WINDOW));
        for (JobPost jobPost : targets) {
            // 발송 기록을 먼저 남긴다 — 알림이 실패해도 재발송하지 않는다(알림은 부가 기능).
            jobPost.markUnfilledWarned(now);
            notificationSender.notifyUnfilledWarning(jobPost.getEmployerId(), jobPost.getId());
            log.info("미충원 경고: jobPostId={}, employerId={}, 충원 {}/{}, 마감={}",
                    jobPost.getId(), jobPost.getEmployerId(),
                    jobPost.getFilledCount(), jobPost.getRecruitCount(),
                    jobPost.getApplicationDeadline());
        }
    }
}
