package com.ssafy.jobup.domain.application.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 공고 지원(신청) — 선착순 신청(F13·F14)·대기열(F16)·승계(F17)의 기반 (V9 스키마).
 * <p>
 * (공고, 회원)당 행은 영원히 1개다(UNIQUE) — 취소해도 지우지 않고, 재신청은 이 행의 재활성화.
 */
@Entity
@Table(name = "application")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Application {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // employerId·memberId와 같은 이유로 원시 FK 보관 (인증 도입 전)
    @Column(name = "job_post_id", nullable = false)
    private Long jobPostId;

    @Column(name = "member_id", nullable = false)
    private Long memberId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private ApplicationStatus status;

    /**
     * 신청 시각 — 선착순·대기 순번의 유일한 기준 (F13: "신청 시각만이 순서를 결정").
     * 반드시 서버 시계로 찍는다(클라이언트 시각은 부정확·조작 가능). 재활성화 시 리셋.
     */
    @Column(name = "applied_at", nullable = false)
    private LocalDateTime appliedAt;

    // 승계 제안 수락 마감시각 — OFFERED일 때만 값 존재
    @Column(name = "offer_expires_at")
    private LocalDateTime offerExpiresAt;

    @Builder
    private Application(Long jobPostId, Long memberId, ApplicationStatus status, LocalDateTime appliedAt) {
        this.jobPostId = jobPostId;
        this.memberId = memberId;
        this.status = status;
        this.appliedAt = appliedAt;
    }

    /** 신청 취소 (F15). 확정·대기 어느 상태에서든 가능. 이미 취소면 멱등(성공 취급). */
    public void cancel() {
        changeStatusTo(ApplicationStatus.CANCELED);
        this.offerExpiresAt = null;
    }

    /**
     * 재신청 = 취소된 행의 재활성화. 새 INSERT가 아니라 이 행을 되살린다
     * — (공고, 회원)당 행 1개 원칙으로 UNIQUE 충돌을 원천 차단하는 설계.
     * 신청 시각은 지금으로 리셋: 재신청자는 줄 맨 뒤로 간다.
     */
    public void reactivate(ApplicationStatus target, LocalDateTime now) {
        changeStatusTo(target);
        this.appliedAt = now;
    }

    /** 승계 제안 (F17) — 대기 선두에게. 자리는 릴레이에 예약된 상태(filled_count 유지). */
    public void offer(LocalDateTime expiresAt) {
        changeStatusTo(ApplicationStatus.OFFERED);
        this.offerExpiresAt = expiresAt;
    }

    /** 제안 수락 — 예약석 착석 (filled_count 변동 없음). */
    public void acceptOffer() {
        changeStatusTo(ApplicationStatus.CONFIRMED);
        this.offerExpiresAt = null;
    }

    /** 제안 거절 — 본인 의사이므로 대기 종료 (결정 A). */
    public void rejectOffer() {
        changeStatusTo(ApplicationStatus.CANCELED);
        this.offerExpiresAt = null;
    }

    /** 제안 만료(무응답) — 대기열 맨 뒤로 (applied_at 리셋, 결정 A). */
    public void expireOffer(LocalDateTime now) {
        changeStatusTo(ApplicationStatus.WAITING);
        this.appliedAt = now;
        this.offerExpiresAt = null;
    }

    // JobPost.changeStatusTo와 같은 관용구 — 같은 상태 재요청은 멱등, 불가 전이는 거부.
    private void changeStatusTo(ApplicationStatus target) {
        if (this.status == target) {
            return;
        }
        if (!this.status.canTransitionTo(target)) {
            throw new IllegalApplicationStateException(this.status, target);
        }
        this.status = target;
    }
}
