package com.ssafy.jobup.domain.ai.repository;

import com.ssafy.jobup.domain.ai.entity.AiJob;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AiJobRepository extends JpaRepository<AiJob, String> {
    long deleteByCreatedAtBefore(java.time.LocalDateTime cutoff);
}
