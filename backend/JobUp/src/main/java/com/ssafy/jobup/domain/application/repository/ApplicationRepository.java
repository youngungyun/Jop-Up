package com.ssafy.jobup.domain.application.repository;

import com.ssafy.jobup.domain.application.entity.Application;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Optional;

public interface ApplicationRepository extends JpaRepository<Application, Long> {

    Optional<Application> findByJobPostIdAndMemberId(Long jobPostId, Long memberId);

    /** 대기번호 계산용 — 같은 공고 WAITING 중 내 앞 인원 수. 동률(같은 시각)은 id로 가른다. */
    @Query("""
            SELECT COUNT(a) FROM Application a
             WHERE a.jobPostId = :jobPostId
               AND a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.WAITING
               AND (a.appliedAt < :appliedAt OR (a.appliedAt = :appliedAt AND a.id < :id))
            """)
    int countWaitingAhead(@Param("jobPostId") Long jobPostId,
                          @Param("appliedAt") LocalDateTime appliedAt,
                          @Param("id") Long id);
}
