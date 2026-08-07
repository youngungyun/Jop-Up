package com.ssafy.jobup.domain.survey.entity;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "worker_survey")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class WorkerSurvey extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // 공고와 맞는 근무였는지
    @Column(name = "job_matched_posting")
    private Boolean jobMatchedPosting;

    // 제시간에 끝났는지
    @Column(name = "finished_on_time")
    private Boolean finishedOnTime;

    // 친절했는지
    @Column(name = "was_friendly")
    private Boolean wasFriendly;

    private Boolean skipped;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "attendance_record_id", nullable = false, unique = true)
    private AttendanceRecord attendanceRecord;

    @Builder
    private WorkerSurvey(
            AttendanceRecord attendanceRecord,
            Boolean skipped,
            Boolean jobMatchedPosting,
            Boolean finishedOnTime,
            Boolean wasFriendly
    ) {
        this.attendanceRecord = attendanceRecord;
        this.skipped = skipped;
        this.jobMatchedPosting = jobMatchedPosting;
        this.finishedOnTime = finishedOnTime;
        this.wasFriendly = wasFriendly;
    }

    /**
     * 응답을 직접 남기지 않은 설문(사용자가 건너뛰거나 유효기간 내 미응답)을 최고점으로 채운다.
     * 모든 문항을 긍정(예)으로 두고 {@code skipped=true}로 표시해, 직접 응답과 구분하면서도
     * 집계상 최고점으로 반영되게 한다.
     */
    public static WorkerSurvey autoMax(AttendanceRecord attendanceRecord) {
        return WorkerSurvey.builder()
                .attendanceRecord(attendanceRecord)
                .skipped(true)
                .jobMatchedPosting(true)
                .finishedOnTime(true)
                .wasFriendly(true)
                .build();
    }

    public static WorkerSurvey submit(
            AttendanceRecord attendanceRecord,
            Boolean jobMatchedPosting,
            Boolean finishedOnTime,
            Boolean wasFriendly
    ) {
        return WorkerSurvey.builder()
                .attendanceRecord(attendanceRecord)
                .skipped(false)
                .jobMatchedPosting(jobMatchedPosting)
                .finishedOnTime(finishedOnTime)
                .wasFriendly(wasFriendly)
                .build();
    }
}