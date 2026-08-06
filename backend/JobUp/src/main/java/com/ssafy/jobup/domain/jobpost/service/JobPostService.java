package com.ssafy.jobup.domain.jobpost.service;

import com.ssafy.jobup.domain.application.service.ApplicationService;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.domain.jobpost.dto.JobPostCreateRequest;
import com.ssafy.jobup.domain.jobpost.dto.JobPostResponse;
import com.ssafy.jobup.domain.jobpost.dto.JobPostSearchCondition;
import com.ssafy.jobup.domain.jobpost.dto.JobPostUpdateRequest;
import com.ssafy.jobup.domain.jobpost.exception.JobPostConditionInvalidException;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.interestdistrict.service.InterestDistrictService;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.jobpost.repository.JobPostSpecification;
import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import com.ssafy.jobup.domain.profile.certification.repository.CertificationRepository;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkConditionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Set;

/**
 * 공고 도메인 서비스 (F04~F07, F09, F11).
 * 클래스 기본은 읽기 전용 트랜잭션, 쓰기 메서드에만 @Transactional을 덧건다.
 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class JobPostService {

    private final JobPostRepository jobPostRepository;
    private final InterestDistrictService interestDistrictService;
    private final WorkConditionRepository workConditionRepository;
    private final CertificationRepository certificationRepository;

    // 출퇴근 코드 자동 생성을 위해 추가
    private final AttendanceCodeService attendanceCodeService;
    private final ApplicationService applicationService;
    private final NotificationSender notificationSender;

    @Transactional
    public Long create(JobPostCreateRequest req) {
        JobPost post = JobPost.builder()
                .employerId(req.employerId())
                .title(req.title())
                .description(req.description())
                .workStartAt(req.workStartAt())
                .workEndAt(req.workEndAt())
                .pay(req.pay())
                .addressBase(req.addressBase())
                .addressDetail(req.addressDetail())
                .bcode(req.bcode())
                .sigunguCode(req.sigunguCode())
                .sido(req.sido())
                .sigungu(req.sigungu())
                .recruitCount(req.recruitCount())
                .applicationDeadline(req.applicationDeadline())
                .minTrustScore(req.minTrustScore())
                .build();
        JobPost savedJobPost = jobPostRepository.save(post);
        applyConditions(savedJobPost, req.workConditionIds(), req.requiredCertificationIds(), req.preferredCertificationIds());
        // 출퇴근 코드 함께 등록
        attendanceCodeService.saveAttendanceCodes(savedJobPost);

        return savedJobPost.getId();
    }

    public JobPostResponse get(Long id) {
        return JobPostResponse.from(findOrThrow(id));
    }

    // 구직자 탐색 (F08~F12): 특정 시군구의 신청 가능한 공고만.
    // 마감기한이 지난 공고는 스케줄러가 아직 마감 처리하기 전이라도 제외한다.
    public List<JobPostResponse> listBySigungu(String sigunguCode) {
        return search(new JobPostSearchCondition(
                List.of(sigunguCode), null, List.of(), List.of(), null, null, null, null));
    }

    // 구직자 피드 (F08): 회원이 등록한 관심 시군구 전체의 신청 가능한 공고.
    // 필터·정렬 규칙은 listBySigungu와 동일 — 지역이 1개냐 여러 개냐만 다르다.
    public List<JobPostResponse> listByMemberInterest(Long memberId) {
        List<String> sigunguCodes = interestDistrictService.getSigunguCodes(memberId);
        if (sigunguCodes.isEmpty()) {
            // 관심구역 미등록 회원 — 빈 피드. 프론트는 이걸 보고 관심구역 등록을 유도한다.
            return List.of();
        }
        return search(new JobPostSearchCondition(
                sigunguCodes, null, List.of(), List.of(), null, null, null, null));
    }

    // 구인자 관리 (F05): 본인 공고 전부 (마감·취소 포함).
    public List<JobPostResponse> listByEmployer(Long employerId) {
        return jobPostRepository
                .findByEmployerIdOrderByCreatedAtDesc(employerId)
                .stream()
                .map(JobPostResponse::from)
                .toList();
    }

    @Transactional
    public void update(Long id, JobPostUpdateRequest req) {
        JobPost post = findOrThrow(id);
        post.update(req.title(), req.description(),
                req.workStartAt(), req.workEndAt(), req.pay(),
                req.addressBase(), req.addressDetail(), req.bcode(),
                req.sigunguCode(), req.sido(), req.sigungu(),
                req.recruitCount(), req.applicationDeadline(), req.minTrustScore());
        applyConditions(post, req.workConditionIds(), req.requiredCertificationIds(), req.preferredCertificationIds());
        // save() 호출이 없다. 트랜잭션 안에서 조회한 엔티티는 '영속 상태'라,
        // 필드를 바꾸면 커밋 시 JPA가 변경을 감지(dirty checking)해 UPDATE를 자동 실행한다.
    }

    // 마감은 구인자가 직접 하지 않는다. 마감기한 도달 시 JobPostCloseScheduler가 전환한다.

    @Transactional
    public void cancel(Long id) {
        findOrThrow(id).cancel(LocalDateTime.now());
        // 근무 자체가 소멸 → 살아있는 신청 일괄 취소 + 그 회원들에게 취소 알림 (계약 이벤트 ②)
        List<Long> affectedMemberIds = applicationService.cancelAllForJobPost(id);
        if (!affectedMemberIds.isEmpty()) {
            notificationSender.notifyJobPostCanceled(affectedMemberIds, id);
        }
    }

    /** 지역 Feed와 일반 검색이 동일한 공개 공고 기준을 사용합니다. */
    public List<JobPostResponse> search(JobPostSearchCondition condition) {
        return jobPostRepository.findAll(
                        JobPostSpecification.search(condition, LocalDateTime.now()),
                        Sort.by(Sort.Direction.ASC, "workStartAt"))
                .stream()
                .map(JobPostResponse::from)
                .toList();
    }

    public List<JobPostResponse> searchByMemberInterest(
            Long memberId,
            String sigunguCode,
            String keyword,
            List<Long> workConditionIds,
            List<Long> certificationIds,
            LocalDateTime workStartFrom,
            LocalDateTime workStartTo,
            LocalTime workStartTimeFrom,
            LocalTime workStartTimeTo
    ) {
        List<String> sigunguCodes = sigunguCode == null || sigunguCode.isBlank()
                ? interestDistrictService.getSigunguCodes(memberId)
                : List.of(sigunguCode.trim());
        if (sigunguCodes.isEmpty()) {
            return List.of();
        }
        return search(new JobPostSearchCondition(
                sigunguCodes, keyword, workConditionIds, certificationIds,
                workStartFrom, workStartTo, workStartTimeFrom, workStartTimeTo));
    }

    private void applyConditions(
            JobPost post,
            List<Long> workConditionIds,
            List<Long> requiredCertificationIds,
            List<Long> preferredCertificationIds
    ) {
        List<Long> workConditionIdList = distinctIds(workConditionIds);
        List<Long> requiredCertificationIdList = distinctIds(requiredCertificationIds);
        List<Long> preferredCertificationIdList = distinctIds(preferredCertificationIds);

        if (requiredCertificationIdList.stream().anyMatch(Set.copyOf(preferredCertificationIdList)::contains)) {
            throw new JobPostConditionInvalidException();
        }

        post.replaceWorkConditions(findWorkConditions(workConditionIdList));
        post.replaceCertifications(
                findCertifications(requiredCertificationIdList),
                findCertifications(preferredCertificationIdList)
        );
    }

    private List<WorkCondition> findWorkConditions(List<Long> ids) {
        List<WorkCondition> conditions = workConditionRepository.findAllById(ids);
        if (conditions.size() != ids.size()) {
            throw new NoSuchElementException("존재하지 않는 근무 조건 ID가 있습니다.");
        }
        return conditions;
    }

    private List<Certification> findCertifications(List<Long> ids) {
        List<Certification> certifications = certificationRepository.findAllById(ids);
        if (certifications.size() != ids.size()) {
            throw new NoSuchElementException("존재하지 않는 자격증 ID가 있습니다.");
        }
        return certifications;
    }

    private List<Long> distinctIds(List<Long> ids) {
        return ids == null ? List.of() : ids.stream().filter(java.util.Objects::nonNull).distinct().toList();
    }

    private JobPost findOrThrow(Long id) {
        return jobPostRepository.findById(id)
                .orElseThrow(() -> new NoSuchElementException("공고를 찾을 수 없습니다. id=" + id));
    }
}
