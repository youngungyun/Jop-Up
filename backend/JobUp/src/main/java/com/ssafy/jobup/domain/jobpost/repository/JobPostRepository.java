package com.ssafy.jobup.domain.jobpost.repository;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 공고 저장소. JpaRepository를 상속하면 save/findById/findAll/delete 등 기본 CRUD가 자동 제공된다.
 * 메서드 이름 규칙(Query Method)만 지키면 Spring Data JPA가 쿼리를 만들어 준다.
 */
public interface JobPostRepository extends JpaRepository<JobPost, Long>, JpaSpecificationExecutor<JobPost> {

    // 구직자 탐색(F08~F12): 특정 시군구의 신청 가능한 공고를 근무 시작 빠른 순으로.
    //
    // status=OPEN 만으로는 부족하다. 자동 마감 스케줄러가 도는 사이(최대 1분)에는
    // 마감기한이 지났는데 아직 OPEN인 공고가 남아 있어, 그대로 노출하면 헛클릭이 된다.
    // 그래서 마감기한도 함께 본다.
    List<JobPost> findBySigunguCodeAndStatusAndApplicationDeadlineAfterOrderByWorkStartAtAsc(
            String sigunguCode, JobPostStatus status, LocalDateTime now);

    // 구직자 피드(F08): 여러 시군구(회원의 관심구역 전체)를 IN 절로 한 번에 조회.
    // 필터·정렬 조건은 위 단일 시군구 조회와 동일하다.
    List<JobPost> findBySigunguCodeInAndStatusAndApplicationDeadlineAfterOrderByWorkStartAtAsc(
            List<String> sigunguCodes, JobPostStatus status, LocalDateTime now);

    // 구인자 관리(F05): 본인이 올린 공고 전부를 최근 등록 순으로.
    // 구직자 목록과 달리 걸러내지 않는다 — 마감·취소된 공고도 관리 화면엔 보여야 한다.
    List<JobPost> findByEmployerIdOrderByCreatedAtDesc(Long employerId);

    /**
     * 자리 하나 점유 시도 — 선착순 신청(F13)의 심장.
     * <p>
     * 잔여 확인(WHERE)과 점유(SET)를 한 문장에 봉인해 확인-행동 틈을 없앤다.
     * 동시에 몰려도 DB 행 잠금이 줄을 세우고, 대기자는 앞사람이 만든 최신 값으로
     * 조건을 재평가하므로 정원 초과 확정(NF1)이 원천 불가능하다.
     *
     * @return 1 = 자리 획득(확정), 0 = 정원 참(대기열로)
     */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE JobPost jp
               SET jp.filledCount = jp.filledCount + 1
             WHERE jp.id = :jobPostId
               AND jp.filledCount < jp.recruitCount
            """)
    int tryOccupySeat(@Param("jobPostId") Long jobPostId);

    /** 자리 반납 (취소 시 대기열이 없을 때만 호출) — tryOccupySeat의 거울. 0 밑으로 못 내려가게 조건 가드. */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE JobPost jp
               SET jp.filledCount = jp.filledCount - 1
             WHERE jp.id = :jobPostId
               AND jp.filledCount > 0
            """)
    int releaseSeat(@Param("jobPostId") Long jobPostId);

    /** 미충원 경고 대상 — OPEN이고 마감이 :until 안으로 다가왔는데 정원 미달, 아직 미경고. */
    @Query("""
            SELECT jp FROM JobPost jp
             WHERE jp.status = com.ssafy.jobup.domain.jobpost.entity.JobPostStatus.OPEN
               AND jp.applicationDeadline > :now
               AND jp.applicationDeadline <= :until
               AND jp.filledCount < jp.recruitCount
               AND jp.unfilledWarnedAt IS NULL
            """)
    List<JobPost> findUnfilledWarningTargets(
            @Param("now") LocalDateTime now, @Param("until") LocalDateTime until);

    /**
     * 모집 마감기한이 지난 OPEN 공고를 일괄 마감한다(자동 마감).
     * <p>
     * 엔티티를 하나씩 불러 상태를 바꾸지 않고 단일 UPDATE로 처리한다. DB가 한 번에
     * 판정하므로 여러 인스턴스가 동시에 돌아도 중복 전환이 생기지 않는다.
     *
     * @return 마감된 공고 수
     */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE JobPost j
               SET j.status = com.ssafy.jobup.domain.jobpost.entity.JobPostStatus.CLOSED
             WHERE j.status = com.ssafy.jobup.domain.jobpost.entity.JobPostStatus.OPEN
               AND j.applicationDeadline <= :now
            """)
    int closeExpired(@Param("now") LocalDateTime now);
}
