package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.notification.NotificationSender;
import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import com.ssafy.jobup.domain.survey.entity.WorkerSurvey;
import com.ssafy.jobup.domain.survey.repository.EmployerSurveyRepository;
import com.ssafy.jobup.domain.survey.repository.WorkerSurveyRepository;
import com.ssafy.jobup.domain.survey.support.SurveyFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class SurveyLifecycleServiceTest {

    private static final Long RECORD_ID = 1L;
    private static final Long JOB_POST_ID = 2L;
    private static final Long EMPLOYER_ID = 10L;
    private static final Long WORKER_ID = 100L;
    private static final Instant NOW = Instant.parse("2026-08-10T09:05:00Z");

    @Mock
    private AttendanceRecordRepository recordRepository;
    @Mock
    private WorkerSurveyRepository workerSurveyRepository;
    @Mock
    private EmployerSurveyRepository employerSurveyRepository;
    @Mock
    private NotificationSender notificationSender;

    @InjectMocks
    private SurveyLifecycleService surveyLifecycleService;

    private AttendanceRecord completedRecord() {
        return SurveyFixtures.completedRecord(RECORD_ID, JOB_POST_ID, EMPLOYER_ID, WORKER_ID);
    }

    @Test
    @DisplayName("requestSurvey - 발송 시각을 기록하고 근로자·구인자에게 설문 요청 알림을 보낸다")
    void requestSurvey_marksAndNotifies() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));

        surveyLifecycleService.requestSurvey(RECORD_ID, NOW);

        assertThat(record.getSurveyRequestedAt()).isEqualTo(NOW);
        verify(notificationSender)
                .notifySurveyRequest(List.of(WORKER_ID, EMPLOYER_ID), JOB_POST_ID);
    }

    @Test
    @DisplayName("requestSurvey - 이미 발송된 근무는 중복 발송하지 않는다(멱등)")
    void requestSurvey_alreadyRequested_skips() {
        AttendanceRecord record = completedRecord();
        record.markSurveyRequested(Instant.parse("2026-08-10T09:04:00Z"));
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));

        surveyLifecycleService.requestSurvey(RECORD_ID, NOW);

        verify(notificationSender, never()).notifySurveyRequest(any(), any());
    }

    @Test
    @DisplayName("autoMaxExpiredSurveys - 두 설문이 모두 없으면 각각 최고점으로 채운다")
    void autoMaxExpired_fillsBothWhenMissing() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));
        given(workerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);
        given(employerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        surveyLifecycleService.autoMaxExpiredSurveys(RECORD_ID);

        ArgumentCaptor<WorkerSurvey> workerCaptor = ArgumentCaptor.forClass(WorkerSurvey.class);
        verify(workerSurveyRepository).save(workerCaptor.capture());
        WorkerSurvey worker = workerCaptor.getValue();
        assertThat(worker.getSkipped()).isTrue();
        assertThat(worker.getJobMatchedPosting()).isTrue();
        assertThat(worker.getFinishedOnTime()).isTrue();
        assertThat(worker.getWasFriendly()).isTrue();

        ArgumentCaptor<EmployerSurvey> employerCaptor = ArgumentCaptor.forClass(EmployerSurvey.class);
        verify(employerSurveyRepository).save(employerCaptor.capture());
        EmployerSurvey employer = employerCaptor.getValue();
        assertThat(employer.getSkipped()).isTrue();
        assertThat(employer.getWorkedDiligently()).isTrue();
        assertThat(employer.getWouldRehire()).isTrue();
        assertThat(employer.getArrivedOnTime()).isTrue();
    }

    @Test
    @DisplayName("autoMaxExpiredSurveys - 한쪽이 이미 응답됐으면 없는 쪽만 채운다")
    void autoMaxExpired_fillsOnlyMissingSide() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));
        given(workerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(true);
        given(employerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        surveyLifecycleService.autoMaxExpiredSurveys(RECORD_ID);

        verify(workerSurveyRepository, never()).save(any());
        verify(employerSurveyRepository).save(any(EmployerSurvey.class));
    }
}
