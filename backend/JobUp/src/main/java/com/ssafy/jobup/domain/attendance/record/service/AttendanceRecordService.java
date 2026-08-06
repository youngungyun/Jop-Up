package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.AttendanceTimeValidator;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.dto.response.WorkCountSummaryResponse;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.Collection;
import java.util.Map;
import java.util.stream.Collectors;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.NOT_STARTED;

@Service
@RequiredArgsConstructor
public class AttendanceRecordService {

    private final AttendanceRecordRepository recordRepository;
    private final MemberRepository memberRepository;
    private final Clock clock;
    private final AttendanceTimeValidator timeValidator;
    private final JobPostRepository jobPostRepository;


    /**
     * 출근 기록 엔티티 저장
     * @param workerId
     * @param jobPostId
     */
    @Transactional
    public void saveAttendanceRecords(Long workerId, Long jobPostId) {
        if (recordRepository.existsByWorkerIdAndJobPostId(workerId, jobPostId)) {
            return;
        }
        var worker = memberRepository.getReferenceById(workerId);
        var jobPost = jobPostRepository.getReferenceById(jobPostId);

        var attendanceRecord = AttendanceRecord.builder()
                .worker(worker)
                .jobPost(jobPost)
                .build();
        recordRepository.save(attendanceRecord);
    }

    /**
     * 근무 취소시 레코드 삭제. 아직 시작 안 한 기록만 지운다
     * @param workerId
     * @param jobPostId
     */
    @Transactional
    public void deleteAttendanceRecord(Long workerId, Long jobPostId) {
        recordRepository.deleteByWorkerIdAndJobPostIdAndStatus(workerId, jobPostId, NOT_STARTED);
    }

    /**
     * 여러 공고에 대한 근로자의 출퇴근 상태를 공고 ID→상태로 묶어 돌려준다.
     * 일정 목록이 근무별 출근/퇴근 상태를 붙이거나 완료 근무를 걸러낼 때 쓴다.
     */
    @Transactional(readOnly = true)
    public Map<Long, AttendanceStatus> getStatusesByJobPostIds(
            Long workerId, Collection<Long> jobPostIds) {
        if (jobPostIds.isEmpty()) {
            return Map.of();
        }
        return recordRepository.findByWorkerIdAndJobPostIdIn(workerId, jobPostIds).stream()
                .collect(Collectors.toMap(
                        record -> record.getJobPost().getId(),
                        AttendanceRecord::getStatus,
                        (first, second) -> first));
    }

    /**
     * 근무 횟수 요약 조회.
     * <p>
     * 완료 비율은 내려주지 않는다. 두 카운트만 있으면 클라이언트가 계산할 수 있고,
     * 표시 형식(반올림 여부, 이력 0건일 때의 문구)은 화면마다 다르기 때문이다.
     *
     * @param workerId 조회할 근로자 ID
     * @return 총 근무 횟수(노쇼 포함)와 COMPLETED 상태인 근무 횟수
     */
    @Transactional(readOnly = true)
    public WorkCountSummaryResponse getWorkCountSummary(Long workerId) {
        return new WorkCountSummaryResponse(
                recordRepository.countByWorkerId(workerId),
                recordRepository.countByWorkerIdAndStatus(workerId, AttendanceStatus.COMPLETED)
        );
    }

    /**
     * 출근 처리
     * @param workerId 출근한 근로자 ID
     * @param jobPostId 공고 ID
     * @return 현재 기록 엔티티
     */
    @Transactional
    public AttendanceRecord checkIn(Long workerId, Long jobPostId) {
        var attendanceRecord = getByWorkerIdAndJobPostId(workerId, jobPostId);
        Instant now = clock.instant();

        timeValidator.isValidCheckIn(attendanceRecord.getJobPost().getWorkStartAt(), now);

        return attendanceRecord.checkIn(now);
    }

    /**
     * 퇴근 처리
     * @param workerId 퇴근 근로자 ID
     * @param jobPostId 공고 ID
     * @return 현재 기록 엔티티
     */
    @Transactional
    public AttendanceRecord checkOut(Long workerId, Long jobPostId) {
        var attendanceRecord = getByWorkerIdAndJobPostId(workerId, jobPostId);
        Instant now = clock.instant();

        timeValidator.isValidCheckOut(attendanceRecord.getJobPost().getWorkEndAt(), now);

        return attendanceRecord.checkOut(now);
    }

    private AttendanceRecord getByWorkerIdAndJobPostId(Long workerId, Long jobPostId) throws
            AttendanceRecordNotFoundException {
        return recordRepository.findByWorkerIdAndJobPostId(workerId, jobPostId)
                .orElseThrow(() -> new AttendanceRecordNotFoundException());
    }
}
