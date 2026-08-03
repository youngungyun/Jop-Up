package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.AttendanceTimeValidator;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;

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
     * 총 근무 횟수 조회(노쇼 포함)
     * @param workerId
     * @return
     */
    @Transactional(readOnly = true)
    public Integer getTotalWorkCount(Long workerId) {
        return recordRepository.countByWorkerId(workerId);
    }

    @Transactional(readOnly = true)
    public Integer getCompletedWorkRatio(Long workerId, Integer totalCount) {
        if (totalCount == 0) {
            return 0;
        }
        int completedCount = recordRepository.countByWorkerIdAndStatus(workerId, AttendanceStatus.COMPLETED);
        return (completedCount / totalCount) * 100;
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
