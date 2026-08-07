package com.ssafy.jobup.domain.survey.repository;

import com.ssafy.jobup.domain.survey.dto.response.EmployerSurveySummaryResponse;
import com.ssafy.jobup.domain.survey.entity.WorkerSurvey;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface WorkerSurveyRepository extends JpaRepository<WorkerSurvey, Long> {

    boolean existsByAttendanceRecordId(Long attendanceRecordId);

    @Query(
            """
            SELECT new com.ssafy.jobup.domain.survey.dto.response.EmployerSurveySummaryResponse(
                COUNT(ws),
                COALESCE(SUM(CASE WHEN ws.jobMatchedPosting = true OR ws.jobMatchedPosting IS NULL THEN 1L ELSE 0L END), 0L),
                COALESCE(SUM(CASE WHEN ws.finishedOnTime = true OR ws.finishedOnTime IS NULL THEN 1L ELSE 0L END), 0L),
                COALESCE(SUM(CASE WHEN ws.wasFriendly = true OR ws.wasFriendly IS NULL THEN 1L ELSE 0L END), 0L)
            ) 
            FROM WorkerSurvey ws
            WHERE ws.attendanceRecord.jobPost.employerId = :employerId
            """
    )
    EmployerSurveySummaryResponse getSummary(Long employerId);
}
