package com.ssafy.jobup.domain.attendance.code.entity;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import java.time.Instant;

@Entity
@Table(name = "attendance_code", uniqueConstraints = {
        @UniqueConstraint(
                name = "uq_attendance_code_job_type",
                columnNames = {"job_post_id", "code_type"}
        )
})
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class AttendanceCode {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    @Column(name = "code_type", nullable = false, comment = "출/퇴근 코드 구분")
    private CodeType codeType;

    @Column(nullable = false, unique = true, updatable = false)
    private String code;

    @Column(name = "revoked_at")
    private Instant revokedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false)
    private JobPost jobPost;

    @Builder
    private AttendanceCode(
            CodeType codeType,
            String code,
            JobPost jobPost
    ) {
        this.codeType = codeType;
        this.code = code;
        this.jobPost = jobPost;
    }

    public void revoke(Instant at) {
        if (this.revokedAt != null) {
            return;
        }
        revokedAt = at;
    }
}
