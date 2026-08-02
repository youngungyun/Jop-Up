package com.ssafy.jobup.domain.application.service;

import com.ssafy.jobup.domain.application.dto.ApplicationCreateRequest;
import com.ssafy.jobup.domain.application.dto.ApplicationResponse;
import com.ssafy.jobup.domain.application.entity.Application;
import com.ssafy.jobup.domain.application.entity.ApplicationStatus;
import com.ssafy.jobup.domain.application.exception.ApplyNotAllowedException;
import com.ssafy.jobup.domain.application.repository.ApplicationRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class ApplicationService {

    private final ApplicationRepository applicationRepository;
    private final JobPostRepository jobPostRepository;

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

        // ⑤ 응답 — 대기면 대기번호(내 앞 WAITING 수 + 1) 계산
        return toResponse(application);
    }

    private ApplicationResponse toResponse(Application application) {
        Integer waitingNumber = application.getStatus() == ApplicationStatus.WAITING
                ? applicationRepository.countWaitingAhead(
                        application.getJobPostId(), application.getAppliedAt(), application.getId()) + 1
                : null;
        return ApplicationResponse.from(application, waitingNumber);
    }
}
