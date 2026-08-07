package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.survey.dto.response.PendingSurveyResponse;
import com.ssafy.jobup.domain.survey.entity.SurveyRole;
import com.ssafy.jobup.domain.survey.support.SurveyFixtures;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Duration;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class SurveyQueryServiceTest {

    private static final Long MEMBER_ID = 100L;
    private static final Long EXPIRY_HOURS = 24L;
    private static final Instant REQUESTED_AT = Instant.parse("2026-08-10T09:05:00Z");

    @Mock
    private AttendanceRecordRepository recordRepository;

    private SurveyQueryService surveyQueryService;

    @BeforeEach
    void setUp() {
        surveyQueryService = new SurveyQueryService(recordRepository, EXPIRY_HOURS);
    }

    @Test
    @DisplayName("findPendingSurveys - 근로자·구인자 대기 항목을 역할·마감시각과 함께 합쳐 내려준다")
    void findPendingSurveys_combinesBothRoles() {
        AttendanceRecord asWorker = SurveyFixtures.completedRecord(1L, 2L, 10L, MEMBER_ID);
        asWorker.markSurveyRequested(REQUESTED_AT);
        AttendanceRecord asEmployer = SurveyFixtures.completedRecord(3L, 4L, MEMBER_ID, 200L);
        asEmployer.markSurveyRequested(REQUESTED_AT);

        given(recordRepository.findWorkerPendingSurveys(MEMBER_ID)).willReturn(List.of(asWorker));
        given(recordRepository.findEmployerPendingSurveys(MEMBER_ID)).willReturn(List.of(asEmployer));

        List<PendingSurveyResponse> pending = surveyQueryService.findPendingSurveys(MEMBER_ID);

        assertThat(pending).hasSize(2);

        PendingSurveyResponse worker = pending.get(0);
        assertThat(worker.role()).isEqualTo(SurveyRole.WORKER);
        assertThat(worker.attendanceRecordId()).isEqualTo(1L);
        assertThat(worker.jobPostId()).isEqualTo(2L);
        assertThat(worker.jobTitle()).isEqualTo("행사 스태프 모집");
        assertThat(worker.deadline()).isEqualTo(REQUESTED_AT.plus(Duration.ofHours(EXPIRY_HOURS)));

        PendingSurveyResponse employer = pending.get(1);
        assertThat(employer.role()).isEqualTo(SurveyRole.EMPLOYER);
        assertThat(employer.attendanceRecordId()).isEqualTo(3L);
        assertThat(employer.jobPostId()).isEqualTo(4L);
    }

    @Test
    @DisplayName("findPendingSurveys - 대기 항목이 없으면 빈 목록")
    void findPendingSurveys_empty() {
        given(recordRepository.findWorkerPendingSurveys(MEMBER_ID)).willReturn(List.of());
        given(recordRepository.findEmployerPendingSurveys(MEMBER_ID)).willReturn(List.of());

        assertThat(surveyQueryService.findPendingSurveys(MEMBER_ID)).isEmpty();
    }
}
