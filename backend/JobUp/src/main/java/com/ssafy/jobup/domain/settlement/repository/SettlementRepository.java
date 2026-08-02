package com.ssafy.jobup.domain.settlement.repository;

import com.ssafy.jobup.domain.settlement.entity.Settlement;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SettlementRepository extends JpaRepository<Settlement, Long> {

    boolean existsByAttendanceRecordId(Long attendanceRecordId);

    @EntityGraph(attributePaths = "jobPost")
    List<Settlement> findTop20ByWorkerIdOrderBySettledAtDesc(Long workerId);
}
