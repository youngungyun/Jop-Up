package com.ssafy.jobup.domain.jobpost.entity;

import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "job_post")

@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED) // JPA가 리플렉션으로 쓰는 기본 생성자. 외부 직접 호출은 막는다.
public class JobPost {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY) // MySQL AUTO_INCREMENT
    private Long id;

    // 작성자(구인자). 지금은 인증이 없어 FK id를 원시 타입으로만 보관한다.
    // 추후 JWT 도입 시 @ManyToOne Member 로 승격 가능.
    @Column(name = "employer_id", nullable = false)
    private Long employerId;

    @Column(nullable = false, length = 100)
    private String title;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(name = "work_start_at", nullable = false)
    private LocalDateTime workStartAt;

    @Column(name = "work_end_at", nullable = false)
    private LocalDateTime workEndAt;

    @Column(nullable = false)
    private Integer pay; // 1인이 근로를 모두 마쳤을 때 받는 총액(원)

    @Column(name = "address_base", nullable = false)
    private String addressBase;

    @Column(name = "address_detail")
    private String addressDetail;

    @Column(nullable = false, columnDefinition = "CHAR(10)")
    private String bcode; // 법정동 코드 10자리

    @Column(name = "sigungu_code", nullable = false, columnDefinition = "CHAR(5)")
    private String sigunguCode; // 시군구 코드 5자리 (구직자 탐색 필터 기준)

    @Column(nullable = false, length = 20)
    private String sido;

    @Column(nullable = false, length = 40)
    private String sigungu;

    @Column(name = "recruit_count", nullable = false)
    private Integer recruitCount; // 총 정원 (불변)

    @Column(name = "filled_count", nullable = false)
    private Integer filledCount; // 확정 인원 (잔여 = recruitCount - filledCount)

    @Column(name = "application_deadline", nullable = false)
    private LocalDateTime applicationDeadline;

    // 신청 가능한 최소 신뢰 점수(0-100). NULL이면 신뢰 점수 제한 없음.
    // 구인자가 공고 등록 시 선택 입력하며, 구직자 신청 시 이 값 이상이어야 신청된다.
    @Column(name = "min_trust_score")
    private Integer minTrustScore;

    @Enumerated(EnumType.STRING) // enum 이름을 문자열로 저장 (ORDINAL 금지 — 순서 바뀌면 데이터 깨짐)
    @Column(nullable = false, length = 20)
    private JobPostStatus status;

    // 미충원 경고 발송 시각 — NULL이면 미발송. 스케줄러의 중복 발송 방지 기록
    @Column(name = "unfilled_warned_at")
    private LocalDateTime unfilledWarnedAt;

    @OneToMany(mappedBy = "jobPost", cascade = CascadeType.ALL, orphanRemoval = true)
    private final List<JobPostWorkCondition> jobPostWorkConditions = new ArrayList<>();

    @OneToMany(mappedBy = "jobPost", cascade = CascadeType.ALL, orphanRemoval = true)
    private final List<JobPostCertification> jobPostCertifications = new ArrayList<>();

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    @Builder
    private JobPost(Long employerId, String title, String description,
                    LocalDateTime workStartAt, LocalDateTime workEndAt, Integer pay,
                    String addressBase, String addressDetail, String bcode,
                    String sigunguCode, String sido, String sigungu,
                    Integer recruitCount, LocalDateTime applicationDeadline,
                    Integer minTrustScore) {
        this.employerId = employerId;
        this.title = title;
        this.description = description;
        this.workStartAt = workStartAt;
        this.workEndAt = workEndAt;
        this.pay = pay;
        this.addressBase = addressBase;
        this.addressDetail = addressDetail;
        this.bcode = bcode;
        this.sigunguCode = sigunguCode;
        this.sido = sido;
        this.sigungu = sigungu;
        this.recruitCount = recruitCount;
        this.applicationDeadline = applicationDeadline;
        this.minTrustScore = minTrustScore;   // 선택값 — NULL이면 신뢰 점수 제한 없음
        this.filledCount = 0;                 // 생성 시 확정 인원 0
        this.status = JobPostStatus.OPEN;     // 생성 시 모집 중
    }

    // 공고 수정 (F05). 확정 인원(filledCount)·상태·작성자는 여기서 못 바꾼다.
    // 주소 6종은 한 세트로 함께 갱신한다(코드와 표시용 이름이 어긋나지 않도록).
    public void update(String title, String description,
                       LocalDateTime workStartAt, LocalDateTime workEndAt, Integer pay,
                       String addressBase, String addressDetail, String bcode,
                       String sigunguCode, String sido, String sigungu,
                       Integer recruitCount, LocalDateTime applicationDeadline,
                       Integer minTrustScore) {
        this.title = title;
        this.description = description;
        this.workStartAt = workStartAt;
        this.workEndAt = workEndAt;
        this.pay = pay;
        this.addressBase = addressBase;
        this.addressDetail = addressDetail;
        this.bcode = bcode;
        this.sigunguCode = sigunguCode;
        this.sido = sido;
        this.sigungu = sigungu;
        this.recruitCount = recruitCount;
        this.applicationDeadline = applicationDeadline;
        this.minTrustScore = minTrustScore;
    }

    /** 공고의 근무 조건 태그를 요청값으로 완전히 교체합니다. */
    public void replaceWorkConditions(List<WorkCondition> workConditions) {
        jobPostWorkConditions.clear();
        workConditions.forEach(condition ->
                jobPostWorkConditions.add(JobPostWorkCondition.create(this, condition)));
    }

    /** 공고의 필수·우대 자격증 태그를 요청값으로 완전히 교체합니다. */
    public void replaceCertifications(
            List<Certification> requiredCertifications,
            List<Certification> preferredCertifications
    ) {
        jobPostCertifications.clear();
        requiredCertifications.forEach(certification -> jobPostCertifications.add(
                JobPostCertification.create(this, certification, CertificationRequirementType.REQUIRED)));
        preferredCertifications.forEach(certification -> jobPostCertifications.add(
                JobPostCertification.create(this, certification, CertificationRequirementType.PREFERRED)));
    }

    /** 미충원 경고 발송 기록 — 공고당 1회만 나가게 하는 잠금. */
    public void markUnfilledWarned(LocalDateTime now) {
        this.unfilledWarnedAt = now;
    }

    // 공고 마감. 구인자가 직접 부르는 게 아니라, 모집 마감기한이 지나면 시스템이 전환한다.
    public void close() {
        changeStatusTo(JobPostStatus.CLOSED);
    }

    /**
     * 공고 취소 (F05). 행 삭제가 아니라 상태 전환.
     * <p>
     * 마감된 뒤에도 취소할 수 있다 — 가게 사정으로 근무 자체가 취소되는 일이 실제로 있고,
     * 시스템이 막으면 확정자가 그 사실을 모른 채 현장에 나가게 된다.
     * 다만 근무가 이미 시작된 뒤에는 취소가 아니라 정산·노쇼 문제이므로 거부한다.
     */
    public void cancel(LocalDateTime now) {
        if (!now.isBefore(this.workStartAt)) {
            throw new JobPostCancelNotAllowedException();
        }
        changeStatusTo(JobPostStatus.CANCELED);
    }

    /**
     * 상태 전이의 공통 처리.
     * <p>
     * 이미 목표 상태면 아무것도 하지 않는다(멱등). 응답이 유실돼 클라이언트가
     * 재요청하거나 버튼을 두 번 눌러도 실패로 보이지 않게 하기 위함이다.
     * 전이가 불가능한 상태(취소된 공고를 마감하려는 등)면 거부한다.
     */
    private void changeStatusTo(JobPostStatus target) {
        if (this.status == target) {
            return;
        }
        if (!this.status.canTransitionTo(target)) {
            throw new IllegalStateTransitionException(this.status, target);
        }
        this.status = target;
    }
}
