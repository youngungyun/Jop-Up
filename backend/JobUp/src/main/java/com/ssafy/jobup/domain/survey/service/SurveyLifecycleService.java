package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import com.ssafy.jobup.domain.survey.entity.WorkerSurvey;
import com.ssafy.jobup.domain.survey.repository.EmployerSurveyRepository;
import com.ssafy.jobup.domain.survey.repository.WorkerSurveyRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;

/**
 * 상호 평가 설문의 발송·만료 처리를 근무 기록 단위로 수행한다.
 *
 * <p>스케줄러가 대상 목록을 골라 건별로 이 서비스를 호출한다. 건마다 독립 트랜잭션이라
 * 한 건이 실패해도 나머지 처리가 계속된다({@code SuccessionOfferExpiryScheduler}와 같은 패턴).</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SurveyLifecycleService {

    private final AttendanceRecordRepository recordRepository;
    private final WorkerSurveyRepository workerSurveyRepository;
    private final EmployerSurveyRepository employerSurveyRepository;
    private final NotificationSender notificationSender;

    /**
     * 퇴근 완료 근무의 근로자·구인자에게 설문을 발송하고 발송 시각을 기록한다.
     * 발송 시각(surveyRequestedAt)은 응답 유효기간 만료의 기준이 된다.
     *
     * @param recordId 대상 근무 기록 ID
     * @param at 발송 시각
     */
    @Transactional
    public void requestSurvey(Long recordId, Instant at) {
        AttendanceRecord record = recordRepository.findById(recordId).orElse(null);
        // 이미 다른 스케줄러 틱이 발송했다면(멱등) 중복 발송하지 않는다.
        if (record == null || record.getSurveyRequestedAt() != null) {
            return;
        }

        record.markSurveyRequested(at);

        Long workerId = record.getWorker().getId();
        Long employerId = record.getJobPost().getEmployerId();
        Long jobPostId = record.getJobPost().getId();
        // 알림은 트랜잭션 커밋 이후 별도로 발송된다(NotificationDispatchListener).
        notificationSender.notifySurveyRequest(List.of(workerId, employerId), jobPostId);
    }

    /**
     * 응답 유효기간이 지난 설문 중 아직 저장되지 않은 것을 최고점으로 자동 채운다.
     * 근로자·구인자 설문을 각각 독립적으로 판정한다 — 한쪽만 응답했다면 나머지 한쪽만 채운다.
     *
     * @param recordId 대상 근무 기록 ID
     */
    @Transactional
    public void autoMaxExpiredSurveys(Long recordId) {
        AttendanceRecord record = recordRepository.findById(recordId).orElse(null);
        if (record == null) {
            return;
        }

        if (!workerSurveyRepository.existsByAttendanceRecordId(recordId)) {
            workerSurveyRepository.save(WorkerSurvey.autoMax(record));
        }
        if (!employerSurveyRepository.existsByAttendanceRecordId(recordId)) {
            employerSurveyRepository.save(EmployerSurvey.autoMax(record));
        }
    }
}
