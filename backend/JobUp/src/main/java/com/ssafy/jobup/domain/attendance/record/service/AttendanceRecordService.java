package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.AttendanceTimeValidator;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.List;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.COMPLETED;
import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.IN_PROGRESS;

@Service
@RequiredArgsConstructor
public class AttendanceRecordService {

    private final AttendanceRecordRepository recordRepository;
    private final MemberRepository memberRepository;
    private final Clock clock;
    private final AttendanceTimeValidator timeValidator;

    /**
     * 근로자 확정 시 출퇴근 기록 레코드 DB에 저장
     * @param jobPost      해당 공고
     * @param workerIdList 확정된 근로자들의 ID
     */
    @Transactional
    public void saveAttendanceRecords(JobPost jobPost, List<Long> workerIdList) {
        List<AttendanceRecord> recordList = workerIdList.stream()
                                                        .map((id) -> memberRepository.getReferenceById(id))
                                                        .map((worker) -> AttendanceRecord.builder()
                                                                                         .jobPost(jobPost)
                                                                                         .worker(worker)
                                                                                         .build())
                                                        .toList();
        recordRepository.saveAll(recordList);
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
