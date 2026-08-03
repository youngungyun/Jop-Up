package com.ssafy.jobup.domain.attendance.code.service;

import com.ssafy.jobup.domain.attendance.code.dto.response.AttendanceCodeResponse;
import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.AttendanceCodeAccessDeniedException;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.code.repository.AttendanceCodeRepository;
import com.ssafy.jobup.domain.attendance.generator.CodeGenerator;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.exception.JobPostNotFoundException;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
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
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class AttendanceCodeServiceTest {

    private static final Long JOB_POST_ID = 1L;
    private static final Long EMPLOYER_ID = 10L;

    @Mock
    private CodeGenerator codeGenerator;

    @Mock
    private AttendanceCodeRepository codeRepository;

    @Mock
    private JobPostRepository jobPostRepository;

    @InjectMocks
    private AttendanceCodeService codeService;

    @Test
    @DisplayName("saveAttendanceCodes - 공고에 대해 CHECK_IN, CHECK_OUT 코드를 각각 생성해 함께 저장한다")
    void saveAttendanceCodes_savesCheckInAndCheckOutCodes() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        given(codeGenerator.generate()).willReturn("CHECKINCODE", "CHECKOUTCODE");

        codeService.saveAttendanceCodes(jobPost);

        ArgumentCaptor<List<AttendanceCode>> captor = ArgumentCaptor.forClass(List.class);
        verify(codeRepository).saveAll(captor.capture());
        List<AttendanceCode> saved = captor.getValue();
        assertThat(saved)
                .extracting(AttendanceCode::getJobPost, AttendanceCode::getCodeType, AttendanceCode::getCode)
                .containsExactly(
                        tuple(jobPost, CodeType.CHECK_IN, "CHECKINCODE"),
                        tuple(jobPost, CodeType.CHECK_OUT, "CHECKOUTCODE")
                );
    }

    @Test
    @DisplayName("getAttendanceCode - 공고 주인이면 해당 타입의 코드를 반환한다")
    void getAttendanceCode_ownedByEmployer_returnsCode() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "CHECKINCODE");
        given(jobPostRepository.findById(JOB_POST_ID)).willReturn(Optional.of(jobPost));
        given(codeRepository.findByJobPostIdAndCodeType(JOB_POST_ID, CodeType.CHECK_IN))
                .willReturn(Optional.of(attendanceCode));

        AttendanceCodeResponse response = codeService.getAttendanceCode(JOB_POST_ID, EMPLOYER_ID, CodeType.CHECK_IN);

        assertThat(response.code()).isEqualTo("CHECKINCODE");
    }

    @Test
    @DisplayName("getAttendanceCode - 존재하지 않는 공고면 JobPostNotFoundException을 던진다")
    void getAttendanceCode_jobPostNotFound_throwsJobPostNotFoundException() {
        given(jobPostRepository.findById(JOB_POST_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> codeService.getAttendanceCode(JOB_POST_ID, EMPLOYER_ID, CodeType.CHECK_IN))
                .isInstanceOf(JobPostNotFoundException.class);
    }

    @Test
    @DisplayName("getAttendanceCode - 본인이 등록한 공고가 아니면 AttendanceCodeAccessDeniedException을 던진다")
    void getAttendanceCode_notOwner_throwsAttendanceCodeAccessDeniedException() {
        Long otherEmployerId = 999L;
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        given(jobPostRepository.findById(JOB_POST_ID)).willReturn(Optional.of(jobPost));

        assertThatThrownBy(() -> codeService.getAttendanceCode(JOB_POST_ID, otherEmployerId, CodeType.CHECK_IN))
                .isInstanceOf(AttendanceCodeAccessDeniedException.class);
    }

    @Test
    @DisplayName("getByCode - 존재하고 폐기되지 않은 코드면 그대로 반환한다")
    void getByCode_validCode_returnsAttendanceCode() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "CHECKINCODE");
        given(codeRepository.findByCode("CHECKINCODE")).willReturn(Optional.of(attendanceCode));

        AttendanceCode result = codeService.getByCode("CHECKINCODE");

        assertThat(result).isSameAs(attendanceCode);
    }

    @Test
    @DisplayName("getByCode - 존재하지 않는 코드면 InvalidAttendanceCodeException을 던진다")
    void getByCode_codeNotFound_throwsInvalidAttendanceCodeException() {
        given(codeRepository.findByCode("UNKNOWN")).willReturn(Optional.empty());

        assertThatThrownBy(() -> codeService.getByCode("UNKNOWN"))
                .isInstanceOf(InvalidAttendanceCodeException.class);
    }

    @Test
    @DisplayName("getByCode - 폐기된 코드면 InvalidAttendanceCodeException을 던진다")
    void getByCode_revokedCode_throwsInvalidAttendanceCodeException() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        AttendanceCode attendanceCode = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "CHECKINCODE");
        attendanceCode.revoke(Instant.parse("2026-08-09T00:00:00Z"));
        given(codeRepository.findByCode("CHECKINCODE")).willReturn(Optional.of(attendanceCode));

        assertThatThrownBy(() -> codeService.getByCode("CHECKINCODE"))
                .isInstanceOf(InvalidAttendanceCodeException.class);
    }
}
