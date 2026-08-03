package com.ssafy.jobup.domain.application.service;

import com.ssafy.jobup.domain.application.entity.Application;
import com.ssafy.jobup.domain.application.entity.ApplicationStatus;
import com.ssafy.jobup.domain.application.repository.ApplicationRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;

/**
 * 승계 릴레이 (F17). 공석은 즉시 반납되지 않고 대기 선두에게 5분짜리 제안으로 이어진다.
 * 제안 중 자리는 릴레이에 예약된 상태(filled_count 유지) — 결정 기록: notes/문제해결-승계중-자리소유권.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SuccessionService {

    /** 수락 제한시간 — 팀 합의(26.08.02): 5분. */
    private static final Duration OFFER_TTL = Duration.ofMinutes(5);

    private final ApplicationRepository applicationRepository;
    private final JobPostRepository jobPostRepository;
    private final NotificationSender notificationSender;

    /**
     * 예약된 공석 1개를 처리: 대기 선두에게 제안하거나, 조건이 안 되면 자리를 공개 반납.
     * 종결 장치 — 공고가 OPEN이고 신청 마감 전일 때만 제안 발송 (무한 순환 방지).
     */
    @Transactional
    public void relayVacancy(Long jobPostId, LocalDateTime now) {
        JobPost jobPost = jobPostRepository.findById(jobPostId).orElse(null);
        boolean canOffer = jobPost != null
                && jobPost.getStatus() == JobPostStatus.OPEN
                && now.isBefore(jobPost.getApplicationDeadline());
        Application head = canOffer
                ? applicationRepository.findFirstByJobPostIdAndStatusOrderByAppliedAtAscIdAsc(
                        jobPostId, ApplicationStatus.WAITING).orElse(null)
                : null;

        if (head == null) {
            // 마감선 도달 또는 대기열 소진 — 자리 공개 반납
            jobPostRepository.releaseSeat(jobPostId);
            return;
        }

        LocalDateTime expiresAt = now.plus(OFFER_TTL);
        head.offer(expiresAt);
        log.info("승계 제안: applicationId={}, memberId={}, jobPostId={}, 마감={}",
                head.getId(), head.getMemberId(), jobPostId, expiresAt);
        notificationSender.notifySuccessionOffer(head.getMemberId(), jobPostId, expiresAt);

        // 선두 승격으로 남은 대기자 전원의 순번이 당겨짐 — 화면 갱신 신호(휘발성)
        List<Long> waitingIds = applicationRepository
                .findByJobPostIdAndStatusIn(jobPostId, List.of(ApplicationStatus.WAITING))
                .stream().map(Application::getMemberId).toList();
        if (!waitingIds.isEmpty()) {
            notificationSender.notifyQueueChanged(waitingIds, jobPostId);
        }
    }

    /** 만료 처리 + 릴레이 계속. 수락과의 레이스는 tryExpireOffer(조건부 UPDATE)가 판정. */
    @Transactional
    public void expireAndRelay(Long applicationId, Long jobPostId, LocalDateTime now) {
        if (applicationRepository.tryExpireOffer(applicationId, now) == 1) {
            log.info("승계 제안 만료 → 대기열 맨 뒤로: applicationId={}", applicationId);
            relayVacancy(jobPostId, now);
        }
        // 0이면 그 사이 수락/거절됨 — 할 일 없음
    }
}
