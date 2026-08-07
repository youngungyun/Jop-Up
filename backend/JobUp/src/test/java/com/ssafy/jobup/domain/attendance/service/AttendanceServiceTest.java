package com.ssafy.jobup.domain.attendance.service;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.domain.attendance.dto.response.AttendanceResultResponse;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.service.AttendanceRecordService;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.settlement.service.SettlementService;
import com.ssafy.jobup.domain.survey.service.SurveyLifecycleService;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AttendanceServiceTest {

    private static final Long JOB_POST_ID = 1L;
    private static final Long EMPLOYER_ID = 10L;
    private static final Long WORKER_ID = 100L;
    private static final Instant NOW = Instant.parse("2026-08-10T00:30:00Z");

    @Mock
    private AttendanceCodeService codeService;

    @Mock
    private AttendanceRecordService recordService;

    @Mock
    private SettlementService settlementService;

    @Mock
    private TrustScoreService trustScoreService;

    @Mock
    private SurveyLifecycleService surveyLifecycleService;

    @InjectMocks
    private AttendanceService attendanceService;

    @Test
    @DisplayName("attendance - CHECK_IN 코드면 체크인 처리하고 체크인 시각을 담아 응답한다")
    void attendance_checkInCode_checksInAndReturnsCheckInAt() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "CHECKINCODE");
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW);
        given(codeService.getByCode("CHECKINCODE")).willReturn(attendanceCode);
        given(recordService.checkIn(WORKER_ID, JOB_POST_ID)).willReturn(record);

        AttendanceResultResponse response = attendanceService.attendance(WORKER_ID, "CHECKINCODE");

        assertThat(response.type()).isEqualTo(CodeType.CHECK_IN);
        assertThat(response.status()).isEqualTo(AttendanceStatus.IN_PROGRESS);
        assertThat(response.processedAt()).isEqualTo(NOW);
        verify(recordService).checkIn(WORKER_ID, JOB_POST_ID);
        verify(recordService, never()).checkOut(WORKER_ID, JOB_POST_ID);
        verify(settlementService, never()).settle(any());
        // 출근에는 설문을 보내지 않는다.
        verify(surveyLifecycleService, never()).requestSurvey(any(), any());
    }

    @Test
    @DisplayName("attendance - CHECK_OUT 코드면 체크아웃 처리하고 체크아웃 시각을 담아 응답한다")
    void attendance_checkOutCode_checksOutAndReturnsCheckOutAt() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(2L, jobPost, CodeType.CHECK_OUT, "CHECKOUTCODE");
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        record.checkOut(NOW);
        given(codeService.getByCode("CHECKOUTCODE")).willReturn(attendanceCode);
        given(recordService.checkOut(WORKER_ID, JOB_POST_ID)).willReturn(record);

        AttendanceResultResponse response = attendanceService.attendance(WORKER_ID, "CHECKOUTCODE");

        assertThat(response.type()).isEqualTo(CodeType.CHECK_OUT);
        assertThat(response.status()).isEqualTo(AttendanceStatus.COMPLETED);
        assertThat(response.processedAt()).isEqualTo(NOW);
        verify(recordService).checkOut(WORKER_ID, JOB_POST_ID);
        verify(recordService, never()).checkIn(WORKER_ID, JOB_POST_ID);
        verify(settlementService).settle(record);
        // 퇴근 완료 즉시 상호 평가 설문을 발송한다(스케줄러 지연을 기다리지 않는다).
        verify(surveyLifecycleService).requestSurvey(1L, NOW);
    }

    @Test
    @DisplayName("attendance - CHECK_OUT이어도 상태가 COMPLETED가 아니면 정산하지 않는다")
    void attendance_checkOutButNotCompleted_doesNotSettle() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(2L, jobPost, CodeType.CHECK_OUT, "CHECKOUTCODE");
        Member worker = AttendanceFixtures.member(WORKER_ID);
        // 퇴근 처리가 이뤄지지 않아 IN_PROGRESS로 남은 기록
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        given(codeService.getByCode("CHECKOUTCODE")).willReturn(attendanceCode);
        given(recordService.checkOut(WORKER_ID, JOB_POST_ID)).willReturn(record);

        AttendanceResultResponse response = attendanceService.attendance(WORKER_ID, "CHECKOUTCODE");

        assertThat(response.status()).isEqualTo(AttendanceStatus.IN_PROGRESS);
        verify(settlementService, never()).settle(any());
        // 퇴근 처리가 완료되지 않았으면 설문도 보내지 않는다.
        verify(surveyLifecycleService, never()).requestSurvey(any(), any());
    }

    @Test
    @DisplayName("attendance - 이번에 정산됐으면 신뢰 점수를 올린다")
    void attendance_settledNow_addsTrustScore() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(2L, jobPost, CodeType.CHECK_OUT, "CHECKOUTCODE");
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        record.checkOut(NOW);
        given(codeService.getByCode("CHECKOUTCODE")).willReturn(attendanceCode);
        given(recordService.checkOut(WORKER_ID, JOB_POST_ID)).willReturn(record);
        given(settlementService.settle(record)).willReturn(true);

        attendanceService.attendance(WORKER_ID, "CHECKOUTCODE");

        verify(trustScoreService).addTrustScore(WORKER_ID);
    }

    @Test
    @DisplayName("attendance - 이미 정산된 기록이면 신뢰 점수를 올리지 않는다 (재스캔 중복 상승 방지)")
    void attendance_alreadySettled_doesNotAddTrustScore() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(2L, jobPost, CodeType.CHECK_OUT, "CHECKOUTCODE");
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        record.checkOut(NOW);
        given(codeService.getByCode("CHECKOUTCODE")).willReturn(attendanceCode);
        given(recordService.checkOut(WORKER_ID, JOB_POST_ID)).willReturn(record);
        given(settlementService.settle(record)).willReturn(false);

        attendanceService.attendance(WORKER_ID, "CHECKOUTCODE");

        verify(trustScoreService, never()).addTrustScore(any());
    }

    @Test
    @DisplayName("attendance - 코드가 유효하지 않으면 InvalidAttendanceCodeException을 그대로 전파한다")
    void attendance_invalidCode_propagatesInvalidAttendanceCodeException() {
        given(codeService.getByCode("BADCODE")).willThrow(new InvalidAttendanceCodeException("BADCODE"));

        assertThatThrownBy(() -> attendanceService.attendance(WORKER_ID, "BADCODE"))
                .isInstanceOf(InvalidAttendanceCodeException.class);

        verify(recordService, never()).checkIn(any(), any());
        verify(recordService, never()).checkOut(any(), any());
    }

    @Test
    @DisplayName("attendance - 확정된 근로 내역이 없으면 AttendanceRecordNotFoundException을 그대로 전파한다")
    void attendance_recordNotFound_propagatesAttendanceRecordNotFoundException() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "CHECKINCODE");
        given(codeService.getByCode("CHECKINCODE")).willReturn(attendanceCode);
        given(recordService.checkIn(WORKER_ID, JOB_POST_ID)).willThrow(new AttendanceRecordNotFoundException());

        assertThatThrownBy(() -> attendanceService.attendance(WORKER_ID, "CHECKINCODE"))
                .isInstanceOf(AttendanceRecordNotFoundException.class);
    }
}
