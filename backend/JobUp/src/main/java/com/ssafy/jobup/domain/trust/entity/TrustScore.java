package com.ssafy.jobup.domain.trust.entity;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.global.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "trust_score")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class TrustScore extends BaseEntity {

    @Id
    private Long workerId;

    @MapsId
    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "worker_id", nullable = false)
    private Member worker;

    @Column(nullable = false)
    private Integer score;

    @Builder
    private TrustScore(Member worker, Integer initialScore) {
        this.score = initialScore;
        this.worker = worker;
        worker.assignTrustScore(this);
    }
}
