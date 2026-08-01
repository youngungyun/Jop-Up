package com.ssafy.jobup.domain.attendance.code.repository;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.Optional;

public interface AttendanceCodeRepository extends JpaRepository<AttendanceCode, Long> {

    @Query(
    """
    SELECT ac
    FROM AttendanceCode ac
    JOIN FETCH ac.jobPost 
    WHERE ac.code = :code
    """
    )
    Optional<AttendanceCode> findByCode(String code);

    Optional<AttendanceCode> findByJobPostIdAndCodeType(Long jobPostId, CodeType codeType);
}
