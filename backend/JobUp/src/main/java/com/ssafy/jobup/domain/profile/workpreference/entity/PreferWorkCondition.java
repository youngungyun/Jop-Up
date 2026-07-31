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
@Table(name = "prefer_work_condition", comment = "멤버-근무 조건 중간 테이블")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class PreferWorkCondition {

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
    @JoinColumn(name = "work_condition_id", nullable = false)
    private WorkCondition workCondition;

    @Builder
    private PreferWorkCondition(Member member, WorkCondition workCondition) {
        this.member = member;
        this.workCondition = workCondition;
    }
}
