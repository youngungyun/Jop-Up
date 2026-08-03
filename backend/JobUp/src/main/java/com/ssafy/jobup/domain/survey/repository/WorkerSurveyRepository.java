package com.ssafy.jobup.domain.survey.repository;

import com.ssafy.jobup.domain.survey.entity.WorkerSurvey;
import org.springframework.data.jpa.repository.JpaRepository;

public interface WorkerSurveyRepository extends JpaRepository<WorkerSurvey, Long> {

    boolean existsByAttendanceRecordId(Long attendanceRecordId);
}
