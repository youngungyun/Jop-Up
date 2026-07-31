package com.ssafy.jobup.domain.attendance.entity;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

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

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false, updatable = false)
    private JobPost jobPost;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "worker_id", nullable = false, updatable = false)
    private Member worker;

    @Builder
    private AttendanceRecord(JobPost jobPost, Member worker) {
        this.status = AttendanceStatus.NOT_STARTED;
        this.jobPost = jobPost;
        this.worker = worker;
    }

    // TODO: NOT_STARTED가 아니면 예외 발생
    public void checkIn(Instant at) {
        this.checkInAt = at;
        this.status = AttendanceStatus.IN_PROGRESS;
    }

    // TODO: IN_PROGRESS가 아니면 예외 발생
    public void checkOut(Instant at) {
        this.checkOutAt = at;
        this.status = AttendanceStatus.COMPLETED;
    }

    public void markNoShow() {
        this.status = AttendanceStatus.NO_SHOW;
    }
}
