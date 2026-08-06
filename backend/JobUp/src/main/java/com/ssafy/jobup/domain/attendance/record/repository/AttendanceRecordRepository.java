package com.ssafy.jobup.domain.attendance.record.repository;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<AttendanceRecord> findByWorkerIdAndJobPostId(Long workerId, Long jobPostId);

    /**
     * 여러 공고에 대한 근로자의 출퇴근 기록을 한 번에 조회한다(잠금 없음).
     * 일정 목록에서 근무별 출근/퇴근 상태를 붙일 때 쓴다.
     */
    List<AttendanceRecord> findByWorkerIdAndJobPostIdIn(Long workerId, Collection<Long> jobPostIds);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query(
    """
    SELECT ar
        FROM AttendanceRecord ar
        WHERE ar.status = NOT_STARTED
        AND ar.jobPost.workStartAt < :threshold
    """
    )
    List<AttendanceRecord> findExpiredNotStarted(@Param("threshold") LocalDateTime threshold);

    /**
     * 신청 취소 시 근무 기록 정리.
     * <p>
     * 아직 시작 안 한 기록(NOT_STARTED)만 지운다. 출근·퇴근이 찍혔거나 노쇼 처리된 기록은
     * 정산·신뢰 이력의 근거이므로 취소로 지울 수 없다 — Application.cancel()에는 시간 제한이
     * 없어서 근무가 끝난 뒤에도 취소 요청이 들어올 수 있기 때문.
     *
     * @return 지운 기록 수 (0 = 지울 게 없거나 이미 진행된 기록)
     */
    int deleteByWorkerIdAndJobPostIdAndStatus(Long workerId, Long jobPostId, AttendanceStatus status);

    boolean existsByWorkerIdAndJobPostId(Long workerId, Long jobPostId);

    int countByWorkerId(Long workerId);

    int countByWorkerIdAndStatus(Long workerId, AttendanceStatus status);

    /**
     * 상호 평가 설문을 아직 발송하지 않은, 퇴근 완료 후 일정 시간이 지난 근무 기록.
     * (status=COMPLETED, checkOutAt이 기준 시각 이전, surveyRequestedAt이 null)
     */
    List<AttendanceRecord> findByStatusAndCheckOutAtLessThanEqualAndSurveyRequestedAtIsNull(
            AttendanceStatus status, Instant threshold);

    /**
     * 설문 발송 후 응답 유효기간이 지났는데 아직 근로자·구인자 설문 중 하나라도 저장되지 않은 근무 기록.
     * 두 설문이 모두 존재하면(직접 응답 또는 이전 자동 처리) 더 이상 대상에 잡히지 않는다.
     */
    @Query(
    """
    SELECT ar
        FROM AttendanceRecord ar
        WHERE ar.surveyRequestedAt <= :threshold
        AND (
            NOT EXISTS (SELECT 1 FROM WorkerSurvey ws WHERE ws.attendanceRecord = ar)
            OR NOT EXISTS (SELECT 1 FROM EmployerSurvey es WHERE es.attendanceRecord = ar)
        )
    """
    )
    List<AttendanceRecord> findSurveyExpiredNeedingAutoFill(@Param("threshold") Instant threshold);

    /**
     * 근로자 입장에서 평가 대기 중인 근무 기록.
     * (내가 근로자, 퇴근 완료, 설문 발송됨, 아직 내 근로자 설문 미제출)
     */
    @Query(
    """
    SELECT ar
        FROM AttendanceRecord ar
        WHERE ar.worker.id = :memberId
        AND ar.status = COMPLETED
        AND ar.surveyRequestedAt IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM WorkerSurvey ws WHERE ws.attendanceRecord = ar)
    """
    )
    List<AttendanceRecord> findWorkerPendingSurveys(@Param("memberId") Long memberId);

    /**
     * 구인자 입장에서 평가 대기 중인 근무 기록.
     * (내가 공고 작성자, 퇴근 완료, 설문 발송됨, 아직 내 구인자 설문 미제출)
     */
    @Query(
    """
    SELECT ar
        FROM AttendanceRecord ar
        WHERE ar.jobPost.employerId = :memberId
        AND ar.status = COMPLETED
        AND ar.surveyRequestedAt IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM EmployerSurvey es WHERE es.attendanceRecord = ar)
    """
    )
    List<AttendanceRecord> findEmployerPendingSurveys(@Param("memberId") Long memberId);
}
