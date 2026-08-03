package com.ssafy.jobup.domain.ai.repository;

import com.ssafy.jobup.domain.ai.entity.AiJob;
import com.ssafy.jobup.domain.ai.entity.AiJobStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface AiJobRepository extends JpaRepository<AiJob, String> {

    @Query("""
            select job.status as status,
                   job.resultJson as resultJson,
                   job.errorMessage as errorMessage
            from AiJob job
            where job.id = :jobId
            """)
    Optional<AiJobSnapshot> findSnapshotById(@Param("jobId") String jobId);

    long deleteByCreatedAtBefore(java.time.LocalDateTime cutoff);

    interface AiJobSnapshot {
        AiJobStatus getStatus();

        String getResultJson();

        String getErrorMessage();
    }
}
