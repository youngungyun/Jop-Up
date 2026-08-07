package com.ssafy.jobup.domain.survey.entity;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "employer_survey")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class EmployerSurvey extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // 성실하게 근무했는지
    @Column(name = "worked_diligently")
    private Boolean workedDiligently;

    // 다시 고용하고 싶은지
    @Column(name = "would_rehire")
    private Boolean wouldRehire;

    // 제시간에 왔는지
    @Column(name = "arrived_on_time")
    private Boolean arrivedOnTime;

    private Boolean skipped;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "attendance_record_id", nullable = false, unique = true)
    private AttendanceRecord attendanceRecord;

    @Builder
    private EmployerSurvey(
            AttendanceRecord attendanceRecord,
            Boolean skipped,
            Boolean workedDiligently,
            Boolean wouldRehire,
            Boolean arrivedOnTime
            ) {
        this.attendanceRecord = attendanceRecord;
        this.skipped = skipped;
        this.workedDiligently = workedDiligently;
        this.wouldRehire = wouldRehire;
        this.arrivedOnTime = arrivedOnTime;
    }

    /**
     * 응답을 직접 남기지 않은 설문(사용자가 건너뛰거나 유효기간 내 미응답)을 최고점으로 채운다.
     * 모든 문항을 긍정(예)으로 두고 {@code skipped=true}로 표시해, 직접 응답과 구분하면서도
     * 집계상 최고점으로 반영되게 한다.
     */
    public static EmployerSurvey autoMax(AttendanceRecord attendanceRecord) {
        return EmployerSurvey.builder()
                .attendanceRecord(attendanceRecord)
                .skipped(true)
                .workedDiligently(true)
                .wouldRehire(true)
                .arrivedOnTime(true)
                .build();
    }

    public static EmployerSurvey submit(
            AttendanceRecord attendanceRecord,
            Boolean workedDiligently,
            Boolean wouldRehire,
            Boolean arrivedOnTime
    ) {
        return EmployerSurvey.builder()
                .attendanceRecord(attendanceRecord)
                .skipped(false)
                .workedDiligently(workedDiligently)
                .wouldRehire(wouldRehire)
                .arrivedOnTime(arrivedOnTime)
                .build();
    }
}
