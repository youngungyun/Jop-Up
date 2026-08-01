package com.ssafy.jobup.domain.attendance.record.service;

import com.ssafy.jobup.domain.attendance.AttendanceTimeValidator;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.exception.InvalidAttendanceTimeException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AttendanceRecordServiceTest {

    private static final Long JOB_POST_ID = 1L;
    private static final Long EMPLOYER_ID = 10L;
    private static final Long WORKER_ID = 100L;
    private static final Instant NOW = Instant.parse("2026-08-10T00:30:00Z");

    @Mock
    private AttendanceRecordRepository recordRepository;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private AttendanceTimeValidator timeValidator;

    private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);

    private AttendanceRecordService service() {
        return new AttendanceRecordService(recordRepository, memberRepository, clock, timeValidator);
    }

    @Test
    @DisplayName("saveAttendanceRecords - 각 근로자 ID를 참조로 변환해 공고와 함께 레코드를 저장한다")
    void saveAttendanceRecords_savesOneRecordPerWorker() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        Member worker1 = AttendanceFixtures.member(WORKER_ID);
        Member worker2 = AttendanceFixtures.member(200L);
        given(memberRepository.getReferenceById(WORKER_ID)).willReturn(worker1);
        given(memberRepository.getReferenceById(200L)).willReturn(worker2);

        service().saveAttendanceRecords(jobPost, List.of(WORKER_ID, 200L));

        ArgumentCaptor<List<AttendanceRecord>> captor = ArgumentCaptor.forClass(List.class);
        verify(recordRepository).saveAll(captor.capture());
        List<AttendanceRecord> saved = captor.getValue();
        assertThat(saved)
                .extracting(AttendanceRecord::getJobPost, AttendanceRecord::getWorker, AttendanceRecord::getStatus)
                .containsExactly(
                        tuple(jobPost, worker1, AttendanceStatus.NOT_STARTED),
                        tuple(jobPost, worker2, AttendanceStatus.NOT_STARTED)
                );
    }

    @Test
    @DisplayName("checkIn - 시간 검증을 통과하면 현재 시각으로 체크인 처리한다")
    void checkIn_validTime_checksInWithCurrentInstant() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        given(recordRepository.findByWorkerIdAndJobPostId(WORKER_ID, JOB_POST_ID))
                .willReturn(Optional.of(record));

        AttendanceRecord result = service().checkIn(WORKER_ID, JOB_POST_ID);

        assertThat(result.getCheckInAt()).isEqualTo(NOW);
        assertThat(result.getStatus()).isEqualTo(AttendanceStatus.IN_PROGRESS);
        verify(timeValidator).isValidCheckIn(jobPost.getWorkStartAt(), NOW);
    }

    @Test
    @DisplayName("checkIn - 시간 검증에서 예외가 나면 체크인 처리를 하지 않는다")
    void checkIn_invalidTime_doesNotCheckIn() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        given(recordRepository.findByWorkerIdAndJobPostId(WORKER_ID, JOB_POST_ID))
                .willReturn(Optional.of(record));
        doThrow(new InvalidAttendanceTimeException("아직 출근할 수 없습니다."))
                .when(timeValidator).isValidCheckIn(jobPost.getWorkStartAt(), NOW);

        assertThatThrownBy(() -> service().checkIn(WORKER_ID, JOB_POST_ID))
                .isInstanceOf(InvalidAttendanceTimeException.class);

        assertThat(record.getCheckInAt()).isNull();
        assertThat(record.getStatus()).isEqualTo(AttendanceStatus.NOT_STARTED);
    }

    @Test
    @DisplayName("checkIn - 근로자·공고에 해당하는 레코드가 없으면 AttendanceRecordNotFoundException을 던진다")
    void checkIn_recordNotFound_throwsAttendanceRecordNotFoundException() {
        given(recordRepository.findByWorkerIdAndJobPostId(WORKER_ID, JOB_POST_ID))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> service().checkIn(WORKER_ID, JOB_POST_ID))
                .isInstanceOf(AttendanceRecordNotFoundException.class);

        verify(timeValidator, never()).isValidCheckIn(any(), any());
    }

    @Test
    @DisplayName("checkOut - 시간 검증을 통과하면 현재 시각으로 체크아웃 처리한다")
    void checkOut_validTime_checksOutWithCurrentInstant() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(1L, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        given(recordRepository.findByWorkerIdAndJobPostId(WORKER_ID, JOB_POST_ID))
                .willReturn(Optional.of(record));

        AttendanceRecord result = service().checkOut(WORKER_ID, JOB_POST_ID);

        assertThat(result.getCheckOutAt()).isEqualTo(NOW);
        assertThat(result.getStatus()).isEqualTo(AttendanceStatus.COMPLETED);
        verify(timeValidator).isValidCheckOut(jobPost.getWorkEndAt(), NOW);
    }

    @Test
    @DisplayName("checkOut - 근로자·공고에 해당하는 레코드가 없으면 AttendanceRecordNotFoundException을 던진다")
    void checkOut_recordNotFound_throwsAttendanceRecordNotFoundException() {
        given(recordRepository.findByWorkerIdAndJobPostId(WORKER_ID, JOB_POST_ID))
                .willReturn(Optional.empty());

        assertThatThrownBy(() -> service().checkOut(WORKER_ID, JOB_POST_ID))
                .isInstanceOf(AttendanceRecordNotFoundException.class);

        verify(timeValidator, never()).isValidCheckOut(any(), any());
    }
}
