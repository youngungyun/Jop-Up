package com.ssafy.jobup.domain.trust.repository;

import com.ssafy.jobup.domain.trust.entity.EventType;
import com.ssafy.jobup.domain.trust.entity.TrustPenaltyEvent;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TrustPenaltyEventRepository extends JpaRepository<TrustPenaltyEvent, Long> {

    boolean existsByWorkerIdAndJobPostIdAndEventType(
            Long workerId, Long jobPostId, EventType eventType
    );
}
