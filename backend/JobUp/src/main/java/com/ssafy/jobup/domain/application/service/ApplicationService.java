package com.ssafy.jobup.domain.application.service;

import com.ssafy.jobup.domain.application.dto.ApplicationCreateRequest;
import com.ssafy.jobup.domain.application.dto.ApplicationResponse;
import com.ssafy.jobup.domain.application.dto.ConfirmedApplicantResponse;
import com.ssafy.jobup.domain.application.dto.ScheduleItemResponse;
import com.ssafy.jobup.domain.application.dto.WaitlistItemResponse;
import com.ssafy.jobup.domain.application.entity.Application;
import com.ssafy.jobup.domain.application.entity.ApplicationStatus;
import com.ssafy.jobup.domain.application.exception.ApplyNotAllowedException;
import com.ssafy.jobup.domain.application.exception.ApplyRequirementNotMetException;
import com.ssafy.jobup.domain.application.exception.OfferNotAcceptableException;
import com.ssafy.jobup.domain.application.repository.ApplicationRepository;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.service.AttendanceRecordService;
import com.ssafy.jobup.domain.jobpost.entity.CertificationRequirementType;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.profile.certification.repository.ProfileCertificationRepository;
import com.ssafy.jobup.domain.trust.TrustPolicy;
import com.ssafy.jobup.domain.trust.repository.TrustScoreRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Set;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class ApplicationService {

    private final ApplicationRepository applicationRepository;
    private final JobPostRepository jobPostRepository;
    private final SuccessionService successionService;
    private final AttendanceRecordService recordService;
    private final NotificationSender notificationSender;
    private final ProfileCertificationRepository profileCertificationRepository;
    private final TrustScoreRepository trustScoreRepository;
    private final MemberRepository memberRepository;

    @Transactional
    public ApplicationResponse apply(ApplicationCreateRequest req) {
        // 마이크로초로 절단 — DB(DATETIME(6)) 저장값과 메모리 값을 완전히 일치시켜 비교 오류 차단
        LocalDateTime now = LocalDateTime.now().truncatedTo(ChronoUnit.MICROS);

        // ① 공고 로드 + 사전 검증 (OPEN·마감 전. 자리 수 검증은 ③이 원자적으로 담당)
        JobPost jobPost = jobPostRepository.findById(req.jobPostId())
                .orElseThrow(() -> new NoSuchElementException("공고를 찾을 수 없습니다. id=" + req.jobPostId()));
        if (jobPost.getStatus() != JobPostStatus.OPEN
                || !now.isBefore(jobPost.getApplicationDeadline())) {
            throw new ApplyNotAllowedException();
        }

        // ①-b 신청 자격 검증 (F10) — 필수 자격증 보유 + 최소 신뢰 점수 충족.
        // 프론트가 버튼을 잠가 걸러 주지만, 낡은 화면·직접 호출을 막는 서버측 방어선이다.
        verifyApplicantRequirements(jobPost, req.memberId());

        // ② 기존 신청 조회 — 살아있으면(확정/대기) 멱등: 그대로 반환
        Application existing = applicationRepository
                .findByJobPostIdAndMemberId(req.jobPostId(), req.memberId())
                .orElse(null);
        if (existing != null && existing.getStatus() != ApplicationStatus.CANCELED) {
            return toResponse(existing);
        }

        // ③ 자리 점유 시도 (원자적 UPDATE) — 1이면 확정, 0이면 대기
        ApplicationStatus decided = jobPostRepository.tryOccupySeat(req.jobPostId()) == 1
                ? ApplicationStatus.CONFIRMED
                : ApplicationStatus.WAITING;

        // ④ 행 쓰기 — 재신청이면 재활성화, 신규면 INSERT
        Application application;
        if (existing != null) {
            // ③의 벌크 UPDATE가 영속성 컨텍스트를 비우므로(detach) 다시 로드해서 수정
            application = applicationRepository.findById(existing.getId()).orElseThrow();
            application.reactivate(decided, now);
        } else {
            application = applicationRepository.save(Application.builder()
                    .jobPostId(req.jobPostId())
                    .memberId(req.memberId())
                    .status(decided)
                    .appliedAt(now)
                    .build());
        }

        // 출근 기록 엔티티 저장
        if (decided == ApplicationStatus.CONFIRMED) {
            recordService.saveAttendanceRecords(req.memberId(), req.jobPostId());
        }

        // ⑤ 응답 — 대기면 대기번호(내 앞 WAITING 수 + 1) 계산
        return toResponse(application);
    }

    /**
     * 신청 자격 검증. 공고가 요구하는 필수 자격증을 모두 보유하고, 공고가 정한
     * 최소 신뢰 점수 이상이어야 신청할 수 있다.
     * <ul>
     *   <li>자격증: "등록만 되어 있으면 인정"(진위 확인 상태 무관) — 프론트 규칙과 맞춘다.</li>
     *   <li>신뢰 점수: 점수 행이 없으면 초기값({@link TrustPolicy#INITIAL_TRUST_SCORE})으로 본다.</li>
     * </ul>
     */
    private void verifyApplicantRequirements(JobPost jobPost, Long memberId) {
        Set<Long> requiredCertificationIds = jobPost.getJobPostCertifications().stream()
                .filter(item -> item.getRequirementType() == CertificationRequirementType.REQUIRED)
                .map(item -> item.getCertification().getId())
                .collect(Collectors.toSet());
        if (!requiredCertificationIds.isEmpty()) {
            Set<Long> heldCertificationIds = profileCertificationRepository.findByMemberId(memberId).stream()
                    .map(item -> item.getCertification().getId())
                    .collect(Collectors.toSet());
            if (!heldCertificationIds.containsAll(requiredCertificationIds)) {
                throw new ApplyRequirementNotMetException("이 공고가 요구하는 자격증을 모두 보유해야 신청할 수 있습니다.");
            }
        }

        Integer minTrustScore = jobPost.getMinTrustScore();
        if (minTrustScore != null) {
            int myScore = trustScoreRepository.findById(memberId)
                    .map(score -> score.getScore())
                    .orElse(TrustPolicy.INITIAL_TRUST_SCORE);
            if (myScore < minTrustScore) {
                throw new ApplyRequirementNotMetException(
                        "신뢰 점수가 " + minTrustScore + "점 이상이어야 신청할 수 있습니다.");
            }
        }
    }

    /** 신청 취소 (F15). 확정·제안 중이던 자리는 승계 릴레이로 넘긴다. 이미 취소면 멱등. */
    @Transactional
    public ApplicationResponse cancelApplication(Long applicationId) {
        LocalDateTime now = LocalDateTime.now().truncatedTo(ChronoUnit.MICROS);
        Application application = applicationRepository.findById(applicationId)
                .orElseThrow(() -> new NoSuchElementException("신청을 찾을 수 없습니다. id=" + applicationId));
        if (application.getStatus() == ApplicationStatus.CANCELED) {
            return toResponse(application);
        }
        ApplicationStatus before = application.getStatus();
        application.cancel();
        // 신뢰 시스템 취소 통지(임박 취소 페널티)는 범위에서 제외하기로 결정 (26.08.03, 담당 부재)
        if (before == ApplicationStatus.CONFIRMED || before == ApplicationStatus.OFFERED) {
            // 자리(예약 포함)를 쥔 채 취소 → 릴레이로 이관. cancel() 변경분은 릴레이 내 벌크의 flush가 먼저 밀어냄
            successionService.relayVacancy(application.getJobPostId(), now);
        } else if (before == ApplicationStatus.WAITING) {
            // 대기 중 이탈 — 뒤에 섰던 대기자들의 순번이 당겨짐. 화면 갱신 신호(휘발성)
            List<Long> waitingIds = applicationRepository
                    .findByJobPostIdAndStatusIn(
                            application.getJobPostId(), List.of(ApplicationStatus.WAITING))
                    .stream().map(Application::getMemberId).toList();
            if (!waitingIds.isEmpty()) {
                notificationSender.notifyQueueChanged(waitingIds, application.getJobPostId());
            }
        }
        // 근무 기록 엔티티 삭제
        recordService.deleteAttendanceRecord(application.getMemberId(), application.getJobPostId());

        return toResponse(application);
    }

    /** 승계 제안 수락. 만료 스케줄러와의 레이스는 조건부 UPDATE가 판정. 이미 확정이면 멱등. */
    @Transactional
    public ApplicationResponse acceptOffer(Long applicationId) {
        LocalDateTime now = LocalDateTime.now().truncatedTo(ChronoUnit.MICROS);
        int accepted = applicationRepository.tryAcceptOffer(applicationId, now);
        Application application = applicationRepository.findById(applicationId)
                .orElseThrow(() -> new NoSuchElementException("신청을 찾을 수 없습니다. id=" + applicationId));
        if (accepted == 0 && application.getStatus() != ApplicationStatus.CONFIRMED) {
            throw new OfferNotAcceptableException();
        }

        // 출근 기록 엔티티 저장
        recordService.saveAttendanceRecords(application.getMemberId(), application.getJobPostId());

        return toResponse(application);
    }

    /** 승계 제안 거절 → 대기 종료(결정 A) + 릴레이 계속. 이미 취소면 멱등. */
    @Transactional
    public void rejectOffer(Long applicationId) {
        LocalDateTime now = LocalDateTime.now().truncatedTo(ChronoUnit.MICROS);
        int rejected = applicationRepository.tryRejectOffer(applicationId);
        if (rejected == 1) {
            Application application = applicationRepository.findById(applicationId).orElseThrow();
            successionService.relayVacancy(application.getJobPostId(), now);
            return;
        }
        Application application = applicationRepository.findById(applicationId)
                .orElseThrow(() -> new NoSuchElementException("신청을 찾을 수 없습니다. id=" + applicationId));
        if (application.getStatus() != ApplicationStatus.CANCELED) {
            // OFFERED가 아니었음 (이미 만료돼 WAITING으로 갔거나 확정됨)
            throw new OfferNotAcceptableException();
        }
    }

    /**
     * 공고 취소에 따른 일괄 정리 — 살아있는 신청(확정·대기·제안) 전부 취소.
     * 근무 자체가 소멸했으므로 승계 릴레이는 태우지 않는다.
     * @return 취소된 신청들의 회원 id (취소 알림 수신자 목록)
     */
    @Transactional
    public List<Long> cancelAllForJobPost(Long jobPostId) {
        List<Application> affected = applicationRepository.findByJobPostIdAndStatusIn(
                jobPostId, List.of(ApplicationStatus.CONFIRMED, ApplicationStatus.WAITING,
                        ApplicationStatus.OFFERED));
        affected.forEach(application -> {
            boolean wasConfirmed = application.getStatus() == ApplicationStatus.CONFIRMED;
            application.cancel();
            if (wasConfirmed) {
                recordService.deleteAttendanceRecord(application.getMemberId(), jobPostId);
            }
        });
        return affected.stream().map(Application::getMemberId).toList();
    }

    /** 내 대기 목록 (대기 탭) — WAITING + OFFERED. OFFERED가 수락 가능 항목. */
    @Transactional(readOnly = true)
    public List<WaitlistItemResponse> getMyWaitlist(Long memberId) {
        List<Application> waiting = applicationRepository
                .findByMemberIdAndStatusInOrderByAppliedAtAscIdAsc(
                        memberId, List.of(ApplicationStatus.WAITING, ApplicationStatus.OFFERED));
        return waiting.stream().map(application -> {
            JobPost jobPost = jobPostRepository.findById(application.getJobPostId()).orElseThrow();
            // position = 전체 지원자 중 순번(프론트 정의). OFFERED는 선두이므로 정원+1
            int position = application.getStatus() == ApplicationStatus.OFFERED
                    ? jobPost.getRecruitCount() + 1
                    : jobPost.getRecruitCount() + applicationRepository.countWaitingAhead(
                            application.getJobPostId(), application.getAppliedAt(), application.getId()) + 1;
            return new WaitlistItemResponse(
                    application.getId(), jobPost.getId(), jobPost.getTitle(),
                    jobPost.getWorkStartAt(), jobPost.getWorkEndAt(), jobPost.getPay(),
                    jobPost.getRecruitCount(), position,
                    application.getStatus().name(), application.getOfferExpiresAt());
        }).toList();
    }

    /** 내 확정 일정 (일정 탭) — 끝난 근무·퇴근 완료 근무는 제외(정산 도메인 몫). */
    @Transactional(readOnly = true)
    public List<ScheduleItemResponse> getMySchedules(Long memberId) {
        LocalDateTime now = LocalDateTime.now();
        List<Application> confirmed = applicationRepository
                .findByMemberIdAndStatusInOrderByAppliedAtAscIdAsc(
                        memberId, List.of(ApplicationStatus.CONFIRMED));
        // 근무별 출근/퇴근 상태를 한 번에 조회한다. 퇴근 완료 판정과 출근 버튼 상태에 쓴다.
        List<Long> jobPostIds = confirmed.stream().map(Application::getJobPostId).toList();
        Map<Long, AttendanceStatus> attendanceStatuses =
                recordService.getStatusesByJobPostIds(memberId, jobPostIds);
        return confirmed.stream()
                // 퇴근 완료(체크아웃)한 근무는 정산 도메인이 '완료' 카드로 보여주므로,
                // 진행중 일정 목록에서 빼서 같은 근무가 진행중+완료 둘로 뜨지 않게 한다.
                .filter(application ->
                        attendanceStatuses.get(application.getJobPostId()) != AttendanceStatus.COMPLETED)
                .map(application -> {
                    JobPost jobPost = jobPostRepository.findById(application.getJobPostId()).orElseThrow();
                    AttendanceStatus attendanceStatus =
                            attendanceStatuses.get(application.getJobPostId());
                    return new ScheduleItemResponse(
                            application.getId(), application.getJobPostId(), jobPost.getTitle(),
                            jobPost.getWorkStartAt(), jobPost.getWorkEndAt(), jobPost.getPay(),
                            application.getStatus().name(),
                            attendanceStatus == null ? null : attendanceStatus.name());
                })
                .filter(item -> item.endAt().isAfter(now))
                .sorted(java.util.Comparator.comparing(ScheduleItemResponse::startAt))
                .toList();
    }

    /**
     * 공고에 확정된 근로자 명단(구인자 상세 화면). 확정 신청을 회원 이름과 묶어 돌려준다.
     * 확정 시각 컬럼이 없어 신청 시각(appliedAt)을 확정 시각으로 쓴다.
     */
    @Transactional(readOnly = true)
    public List<ConfirmedApplicantResponse> getConfirmedApplicants(Long jobPostId) {
        List<Application> confirmed = applicationRepository
                .findByJobPostIdAndStatusIn(jobPostId, List.of(ApplicationStatus.CONFIRMED));
        if (confirmed.isEmpty()) {
            return List.of();
        }
        List<Long> memberIds = confirmed.stream().map(Application::getMemberId).toList();
        Map<Long, String> names = memberRepository.findAllById(memberIds).stream()
                .collect(Collectors.toMap(Member::getId, Member::getName));
        return confirmed.stream()
                .sorted(java.util.Comparator.comparing(Application::getAppliedAt)
                        .thenComparing(Application::getId))
                .map(application -> new ConfirmedApplicantResponse(
                        application.getMemberId(),
                        names.getOrDefault(application.getMemberId(), ""),
                        application.getAppliedAt()))
                .toList();
    }

    private ApplicationResponse toResponse(Application application) {
        Integer waitingNumber = application.getStatus() == ApplicationStatus.WAITING
                ? applicationRepository.countWaitingAhead(
                        application.getJobPostId(), application.getAppliedAt(), application.getId()) + 1
                : null;
        return ApplicationResponse.from(application, waitingNumber);
    }
}
