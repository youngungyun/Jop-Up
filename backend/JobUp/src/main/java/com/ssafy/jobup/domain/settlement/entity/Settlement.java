package com.ssafy.jobup.domain.settlement.entity;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import java.time.Instant;

@Entity
@Table(name = "settlement")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Settlement {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private Long amount;

    @Column(name = "settled_at", nullable = false)
    private Instant settledAt;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "attendance_record_id", nullable = false)
    private AttendanceRecord attendanceRecord;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "worker_id", nullable = false)
    private Member worker;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false)
    private JobPost jobPost;

    public Settlement(
            Instant settledAt,
            AttendanceRecord attendanceRecord,
            Member worker,
            JobPost jobPost,
            Long amount) {
        this.settledAt = settledAt;
        this.attendanceRecord = attendanceRecord;
        this.worker = worker;
        this.jobPost = jobPost;
        this.amount = amount;
    }
}
