package com.ssafy.jobup.domain.profile.workpreference.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "prefer_work_time")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class PreferWorkTime {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @ManyToOne
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @ManyToOne
    @JoinColumn(name = "work_time_id", nullable = false)
    private WorkTime workTime;

    @Builder
    private PreferWorkTime(Member member, WorkTime workTime) {
        this.member = member;
        this.workTime = workTime;
    }
}
