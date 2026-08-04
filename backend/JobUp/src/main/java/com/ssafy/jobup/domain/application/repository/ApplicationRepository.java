package com.ssafy.jobup.domain.application.repository;

import com.ssafy.jobup.domain.application.entity.Application;
import com.ssafy.jobup.domain.application.entity.ApplicationStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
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

    /** 내 신청 중 특정 상태들만 (대기 탭 = WAITING+OFFERED, 일정 탭 = CONFIRMED). */
    List<Application> findByMemberIdAndStatusInOrderByAppliedAtAscIdAsc(
            Long memberId, List<ApplicationStatus> statuses);

    /** 공고 취소 시 정리 대상 — 그 공고의 살아있는 신청 전부. */
    List<Application> findByJobPostIdAndStatusIn(Long jobPostId, List<ApplicationStatus> statuses);

    /** 대기 선두 — 승계 제안 대상 선정. */
    Optional<Application> findFirstByJobPostIdAndStatusOrderByAppliedAtAscIdAsc(
            Long jobPostId, ApplicationStatus status);

    /** 수락 마감이 지난 제안들 — 만료 스케줄러가 처리 대상 조회. */
    List<Application> findByStatusAndOfferExpiresAtLessThanEqual(
            ApplicationStatus status, LocalDateTime now);

    /** 수락 시도 — "아직 OFFERED이고 안 만료였을 때만" 확정. 만료 스케줄러와의 레이스를 원자적으로 판정. */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE Application a
               SET a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.CONFIRMED,
                   a.offerExpiresAt = NULL
             WHERE a.id = :id
               AND a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.OFFERED
               AND a.offerExpiresAt > :now
            """)
    int tryAcceptOffer(@Param("id") Long id, @Param("now") LocalDateTime now);

    /** 만료 처리 — "아직 OFFERED이고 만료됐을 때만" 대기열 맨 뒤로. 수락과의 레이스를 원자적으로 판정. */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE Application a
               SET a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.WAITING,
                   a.appliedAt = :now,
                   a.offerExpiresAt = NULL
             WHERE a.id = :id
               AND a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.OFFERED
               AND a.offerExpiresAt <= :now
            """)
    int tryExpireOffer(@Param("id") Long id, @Param("now") LocalDateTime now);

    /** 거절 — "아직 OFFERED일 때만". 1이면 릴레이 계속, 0이면 이미 만료/수락됨. */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE Application a
               SET a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.CANCELED,
                   a.offerExpiresAt = NULL
             WHERE a.id = :id
               AND a.status = com.ssafy.jobup.domain.application.entity.ApplicationStatus.OFFERED
            """)
    int tryRejectOffer(@Param("id") Long id);
}
