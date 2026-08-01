package com.ssafy.jobup.domain.attendance.record.repository;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, Long> {

    @Query(
    """
    SELECT ar
    FROM AttendanceRecord ar
    JOIN FETCH ar.jobPost
    WHERE ar.worker.id = :workerId
      AND ar.jobPost.id = :jobPostId
    """
    )
    Optional<AttendanceRecord> findByWorkerIdAndJobPostId(Long workerId, Long jobPostId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query(
    """
    UPDATE AttendanceRecord ar
        SET ar.status = NO_SHOW
    WHERE ar.status = NOT_STARTED
    AND ar.jobPost.workStartAt < :threshold
    """)
    int markNoShowForExpired(@Param("threshold") LocalDateTime threshold);
}
