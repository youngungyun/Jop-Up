package com.ssafy.jobup.domain.interestdistrict.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDateTime;

/**
 * 회원의 관심 행정구역 (F08).
 * <p>
 * 구직자가 시군구 단위로 여러 개 등록하고, 공고 피드는 이 구역들에 속한 공고만 보여준다.
 * 수정 개념이 없다 — 행 하나가 (회원, 시군구) 조합 그 자체라 지우고 다시 추가하면 된다.
 */
@Entity
@Table(name = "member_interest_district")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class InterestDistrict {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // 등록한 회원. 인증 도입 전이라 JobPost.employerId처럼 FK id를 원시 타입으로 보관.
    @Column(name = "member_id", nullable = false)
    private Long memberId;

    @Column(name = "sigungu_code", nullable = false, columnDefinition = "CHAR(5)")
    private String sigunguCode; // job_post.sigungu_code와 값으로 매칭되는 탐색 기준

    @Column(nullable = false, length = 20)
    private String sido; // 표시용

    @Column(nullable = false, length = 40)
    private String sigungu; // 표시용

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Builder
    private InterestDistrict(Long memberId, String sigunguCode, String sido, String sigungu) {
        this.memberId = memberId;
        this.sigunguCode = sigunguCode;
        this.sido = sido;
        this.sigungu = sigungu;
    }
}
