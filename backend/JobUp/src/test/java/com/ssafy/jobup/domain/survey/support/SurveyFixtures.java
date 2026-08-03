package com.ssafy.jobup.domain.survey.support;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;

import java.time.Instant;

/**
 * survey 도메인 테스트가 공유하는 픽스처.
 * {@code attendance.support.AttendanceFixtures}와 같은 형태를 따른다.
 */
public final class SurveyFixtures {

    private SurveyFixtures() {
    }

    /**
     * 출근/퇴근을 모두 마쳐 COMPLETED 상태가 된 근무 기록
     */
    public static AttendanceRecord completedRecord(Long recordId, Long jobPostId, Long employerId, Long workerId) {
        AttendanceRecord record = notStartedRecord(recordId, jobPostId, employerId, workerId);
        record.checkIn(Instant.parse("2026-08-10T00:00:00Z"));
        record.checkOut(Instant.parse("2026-08-10T09:00:00Z"));
        return record;
    }

    /**
     * 아직 출근하지 않은 NOT_STARTED 상태의 근무 기록
     */
    public static AttendanceRecord notStartedRecord(Long recordId, Long jobPostId, Long employerId, Long workerId) {
        var jobPost = AttendanceFixtures.jobPost(jobPostId, employerId);
        var worker = AttendanceFixtures.member(workerId);
        return AttendanceFixtures.attendanceRecord(recordId, jobPost, worker);
    }
}
