package com.ssafy.jobup.domain.trust.service;

import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.trust.entity.EventType;
import com.ssafy.jobup.domain.trust.entity.TrustPenaltyEvent;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.repository.TrustPenaltyEventRepository;
import com.ssafy.jobup.domain.trust.repository.TrustScoreRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class TrustPenaltyService {

    private final MemberRepository memberRepository;
    private final JobPostRepository jobPostRepository;
    private final TrustScoreRepository trustScoreRepository;
    private final TrustPenaltyEventRepository trustPenaltyEventRepository;

    @Transactional
    public void recordPenalty(
            Long workerId,
            Long jobPostId,
            EventType eventType
    ) {
        if (trustPenaltyEventRepository.existsByWorkerIdAndJobPostIdAndEventType(
                workerId, jobPostId, eventType)) {
            return;
        }

        var event = TrustPenaltyEvent.builder()
                .worker(memberRepository.getReferenceById(workerId))
                .jobPost(jobPostRepository.getReferenceById(jobPostId))
                .eventType(eventType)
                .points(eventType.getPoints())
                .build();
        trustPenaltyEventRepository.save(event);

        var trustScore = trustScoreRepository.findById(workerId)
                .orElseThrow(() -> new TrustScoreNotFoundException(workerId));
        trustScore.deduct(eventType.getPoints());
    }
}
