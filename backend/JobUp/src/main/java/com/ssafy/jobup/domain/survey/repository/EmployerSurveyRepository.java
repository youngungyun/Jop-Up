package com.ssafy.jobup.domain.survey.repository;

import com.ssafy.jobup.domain.survey.dto.response.EmployerSurveySummaryResponse;
import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface EmployerSurveyRepository extends JpaRepository<EmployerSurvey, Long> {

    boolean existsByAttendanceRecordId(Long attendanceRecordId);
}
