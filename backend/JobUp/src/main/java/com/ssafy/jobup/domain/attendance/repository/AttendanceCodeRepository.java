package com.ssafy.jobup.domain.attendance.repository;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AttendanceCodeRepository extends JpaRepository<AttendanceCode, Long> {
}
