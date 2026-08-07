package com.ssafy.jobup.domain.attendance.record.entity;

import com.ssafy.jobup.domain.attendance.exception.AttendanceAlreadyCompletedException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNoShowException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNotCheckedInException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.*;

@Entity
@Table(name = "attendance_record", uniqueConstraints =
    @UniqueConstraint(
            name = "uq_attendance_record_job_post_worker",
            columnNames = {"job_post_id", "worker_id"}
    ))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AttendanceRecord extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "check_in_at", comment = "출근 시간")
    private Instant checkInAt;

    @Column(name = "check_out_at", comment = "퇴근 시간")
    private Instant checkOutAt;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private AttendanceStatus status;

    @Column(name = "survey_requested_at", comment = "상호 평가 설문 발송 시각(미발송이면 null)")
    private Instant surveyRequestedAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false, updatable = false)
    private JobPost jobPost;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "worker_id", nullable = false, updatable = false)
    private Member worker;

    @Builder
    private AttendanceRecord(JobPost jobPost, Member worker) {
        this.status = NOT_STARTED;
        this.jobPost = jobPost;
        this.worker = worker;
    }

    /**
     * 출근 처리
     * @param at 출근 시간
     * @return 출근 처리 후 엔티티
     * @throws AttendanceNoShowException 이미 노쇼 처리됨
     * @throws AttendanceAlreadyCompletedException 이미 근무 완료 처리됨
     */
    public AttendanceRecord checkIn(Instant at) throws
            AttendanceNoShowException,
            AttendanceAlreadyCompletedException {
        if (status == NO_SHOW) {
            throw new AttendanceNoShowException();
        } else if (status == COMPLETED) {
            throw new AttendanceAlreadyCompletedException();
        }

        if (checkInAt != null) {
            return this;
        }

        checkInAt = at;
        status = IN_PROGRESS;
        return this;
    }

    /**
     * 퇴근 처리
     * @param at 퇴근 시간
     * @return 퇴근 처리 후 엔티티
     * @throws AttendanceNoShowException 이미 노쇼 처리됨
     * @throws AttendanceNotCheckedInException 출근 처리 없이 퇴근 시도
     */
    public AttendanceRecord checkOut(Instant at) throws
            AttendanceNoShowException,
            AttendanceNotCheckedInException {
        if (status == NO_SHOW) {
            throw new AttendanceNoShowException();
        } else if (status == NOT_STARTED) {
            throw new AttendanceNotCheckedInException();
        }

        if (checkOutAt != null) {
            return this;
        }

        checkOutAt = at;
        status = COMPLETED;
        return this;
    }

    public void markNoShow() {
        this.status = AttendanceStatus.NO_SHOW;
    }

    /**
     * 상호 평가 설문을 발송했음을 기록한다. 발송 시각은 응답 유효기간 만료의 기준이 된다.
     * @param at 발송 시각
     */
    public void markSurveyRequested(Instant at) {
        this.surveyRequestedAt = at;
    }
}
