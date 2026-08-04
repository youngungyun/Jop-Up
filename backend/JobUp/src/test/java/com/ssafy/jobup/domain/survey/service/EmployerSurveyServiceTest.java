package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.survey.dto.request.EmployerSurveyRequest;
import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import com.ssafy.jobup.domain.survey.repository.EmployerSurveyRepository;
import com.ssafy.jobup.domain.survey.support.SurveyFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class EmployerSurveyServiceTest {

    private static final Long RECORD_ID = 1L;
    private static final Long JOB_POST_ID = 2L;
    private static final Long EMPLOYER_ID = 10L;
    private static final Long OTHER_EMPLOYER_ID = 20L;
    private static final Long WORKER_ID = 100L;

    @Mock
    private EmployerSurveyRepository employerSurveyRepository;

    @Mock
    private AttendanceRecordRepository recordRepository;

    @InjectMocks
    private EmployerSurveyService employerSurveyService;

    @Test
    @DisplayName("submit - 응답을 제출하면 skipped=false로 문항 응답이 그대로 저장된다")
    void submit_withAnswers_savesAnswers() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));
        given(employerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        employerSurveyService.submit(EMPLOYER_ID, request(false, true, false, true));

        ArgumentCaptor<EmployerSurvey> captor = ArgumentCaptor.forClass(EmployerSurvey.class);
        verify(employerSurveyRepository).save(captor.capture());
        EmployerSurvey saved = captor.getValue();
        assertThat(saved.getSkipped()).isFalse();
        assertThat(saved.getWorkedDiligently()).isTrue();
        assertThat(saved.getWouldRehire()).isFalse();
        assertThat(saved.getArrivedOnTime()).isTrue();
        assertThat(saved.getAttendanceRecord()).isSameAs(record);
    }

    @Test
    @DisplayName("submit - 스킵하면 skipped=true로 모든 문항이 최고점(예)으로 저장된다")
    void submit_skipped_savesMaxAnswers() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));
        given(employerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        // 건너뛰기는 응답 포기가 아니라 최고점 처리다 — 함께 온 문항 값과 무관하게 모두 예로 저장된다
        employerSurveyService.submit(EMPLOYER_ID, request(true, false, false, false));

        ArgumentCaptor<EmployerSurvey> captor = ArgumentCaptor.forClass(EmployerSurvey.class);
        verify(employerSurveyRepository).save(captor.capture());
        EmployerSurvey saved = captor.getValue();
        assertThat(saved.getSkipped()).isTrue();
        assertThat(saved.getWorkedDiligently()).isTrue();
        assertThat(saved.getWouldRehire()).isTrue();
        assertThat(saved.getArrivedOnTime()).isTrue();
    }

    @Test
    @DisplayName("submit - 근무 기록이 없으면 AttendanceRecordNotFoundException")
    void submit_recordNotFound_throws() {
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> employerSurveyService.submit(EMPLOYER_ID, request(false, true, true, true)))
                .isInstanceOf(AttendanceRecordNotFoundException.class);

        verify(employerSurveyRepository, never()).save(any());
    }

    @Test
    @DisplayName("submit - 자신의 공고가 아니면 SurveyNotAllowedException (타 고용주 평가 차단)")
    void submit_otherEmployersJobPost_throws() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));

        assertThatThrownBy(() -> employerSurveyService.submit(OTHER_EMPLOYER_ID, request(false, true, true, true)))
                .isInstanceOf(SurveyNotAllowedException.class);

        verify(employerSurveyRepository, never()).save(any());
    }

    @Test
    @DisplayName("submit - 아직 퇴근하지 않은 근무면 SurveyNotAllowedException")
    void submit_notCompletedRecord_throws() {
        AttendanceRecord record = SurveyFixtures.notStartedRecord(RECORD_ID, JOB_POST_ID, EMPLOYER_ID, WORKER_ID);
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));

        assertThatThrownBy(() -> employerSurveyService.submit(EMPLOYER_ID, request(false, true, true, true)))
                .isInstanceOf(SurveyNotAllowedException.class);

        verify(employerSurveyRepository, never()).save(any());
    }

    @Test
    @DisplayName("submit - 이미 제출한 근무면 SurveyAlreadySubmittedException (중복 제출 차단)")
    void submit_alreadySubmitted_throws() {
        AttendanceRecord record = completedRecord();
        given(recordRepository.findById(RECORD_ID)).willReturn(Optional.of(record));
        given(employerSurveyRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(true);

        assertThatThrownBy(() -> employerSurveyService.submit(EMPLOYER_ID, request(false, true, true, true)))
                .isInstanceOf(SurveyAlreadySubmittedException.class);

        verify(employerSurveyRepository, never()).save(any());
    }

    private AttendanceRecord completedRecord() {
        return SurveyFixtures.completedRecord(RECORD_ID, JOB_POST_ID, EMPLOYER_ID, WORKER_ID);
    }

    private EmployerSurveyRequest request(
            Boolean skipped, Boolean workedDiligently, Boolean wouldRehire, Boolean arrivedOnTime) {
        return new EmployerSurveyRequest(RECORD_ID, skipped, workedDiligently, wouldRehire, arrivedOnTime);
    }
}
