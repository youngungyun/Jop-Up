package com.ssafy.jobup.domain.attendance.record.repository;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<AttendanceRecord> findByWorkerIdAndJobPostId(Long workerId, Long jobPostId);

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
}
