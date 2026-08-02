package com.ssafy.jobup.domain.trust.entity;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "trust_penalty_event")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class TrustPenaltyEvent extends BaseEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    @Column(name = "event_type", nullable = false)
    private EventType eventType;

    @Column(nullable = false)
    private Integer points;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "worker_id", nullable = false)
    private Member worker;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false)
    private JobPost jobPost;

    @Builder
    private TrustPenaltyEvent(
            EventType eventType,
            Integer points,
            Member worker,
            JobPost jobPost) {
        this.eventType = eventType;
        this.points = points;
        this.worker = worker;
        this.jobPost = jobPost;
    }
}
