package com.ssafy.jobup.domain.attendance.controller;

import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.dto.response.AttendanceResultResponse;
import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.service.AttendanceService;
import com.ssafy.jobup.domain.attendance.support.AttendanceWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.time.Instant;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = AttendanceController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(AttendanceWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class AttendanceControllerTest extends AttendanceWebMvcTestSupport {

    @MockitoBean
    private AttendanceService attendanceService;

    @Test
    @DisplayName("POST /api/attendance - 액세스 토큰의 memberId와 요청 코드로 출퇴근 처리하고 결과를 반환한다")
    void attendance_usesPrincipalMemberIdAndRequestCode() throws Exception {
        login(LOGIN_MEMBER_ID);
        Instant processedAt = Instant.parse("2026-08-10T00:30:00Z");
        given(attendanceService.attendance(LOGIN_MEMBER_ID, "CHECKINCODE"))
                .willReturn(new AttendanceResultResponse(CodeType.CHECK_IN, AttendanceStatus.IN_PROGRESS, processedAt));

        mockMvc.perform(post("/api/attendance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"CHECKINCODE\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.type").value("CHECK_IN"))
                .andExpect(jsonPath("$.status").value("IN_PROGRESS"));

        verify(attendanceService).attendance(LOGIN_MEMBER_ID, "CHECKINCODE");
    }

    @Test
    @DisplayName("POST /api/attendance - 유효하지 않은 코드면 400과 ProblemDetail을 반환한다")
    void attendance_invalidCode_returnsBadRequest() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(attendanceService.attendance(LOGIN_MEMBER_ID, "BADCODE"))
                .willThrow(new InvalidAttendanceCodeException("BADCODE"));

        mockMvc.perform(post("/api/attendance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"BADCODE\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("INVALID_ATTENDANCE_CODE"));
    }

    @Test
    @DisplayName("POST /api/attendance - 확정된 근로 내역이 없으면 404와 ProblemDetail을 반환한다")
    void attendance_recordNotFound_returnsNotFound() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(attendanceService.attendance(LOGIN_MEMBER_ID, "CHECKINCODE"))
                .willThrow(new AttendanceRecordNotFoundException());

        mockMvc.perform(post("/api/attendance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"CHECKINCODE\"}"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("ATTENDANCE_RECORD_NOT_FOUND"));
    }
}
