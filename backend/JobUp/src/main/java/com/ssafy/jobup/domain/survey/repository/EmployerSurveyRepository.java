package com.ssafy.jobup.domain.survey.repository;

import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import org.springframework.data.jpa.repository.JpaRepository;

public interface EmployerSurveyRepository extends JpaRepository<EmployerSurvey, Long> {

    boolean existsByAttendanceRecordId(Long attendanceRecordId);
}
