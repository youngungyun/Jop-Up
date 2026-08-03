package com.ssafy.jobup.domain.attendance.code.controller;

import com.ssafy.jobup.domain.attendance.code.dto.response.AttendanceCodeResponse;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.AttendanceCodeAccessDeniedException;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.domain.attendance.support.AttendanceWebMvcTestSupport;
import com.ssafy.jobup.domain.jobpost.exception.JobPostNotFoundException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = AttendanceCodeController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(AttendanceWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class AttendanceCodeControllerTest extends AttendanceWebMvcTestSupport {

    private static final Long JOB_POST_ID = 1L;

    @MockitoBean
    private AttendanceCodeService codeService;

    @Test
    @DisplayName("GET /api/job-posts/{jobPostId}/code - 액세스 토큰의 memberId와 경로·쿼리 값으로 코드를 조회한다")
    void getAttendanceCode_usesPrincipalMemberIdAndQueryType() throws Exception {
        login(LOGIN_MEMBER_ID, "EMPLOYER");
        given(codeService.getAttendanceCode(JOB_POST_ID, LOGIN_MEMBER_ID, CodeType.CHECK_IN))
                .willReturn(new AttendanceCodeResponse("CHECKINCODE"));

        mockMvc.perform(get("/api/job-posts/{jobPostId}/code", JOB_POST_ID)
                        .param("type", "CHECK_IN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("CHECKINCODE"));

        verify(codeService).getAttendanceCode(JOB_POST_ID, LOGIN_MEMBER_ID, CodeType.CHECK_IN);
    }

    @Test
    @DisplayName("GET /api/job-posts/{jobPostId}/code - 본인이 등록한 공고가 아니면 403과 ProblemDetail을 반환한다")
    void getAttendanceCode_notOwner_returnsForbidden() throws Exception {
        login(OTHER_MEMBER_ID, "EMPLOYER");
        given(codeService.getAttendanceCode(JOB_POST_ID, OTHER_MEMBER_ID, CodeType.CHECK_IN))
                .willThrow(new AttendanceCodeAccessDeniedException());

        mockMvc.perform(get("/api/job-posts/{jobPostId}/code", JOB_POST_ID)
                        .param("type", "CHECK_IN"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("ATTENDANCE_CODE_ACCESS_DENIED"));
    }

    @Test
    @DisplayName("GET /api/job-posts/{jobPostId}/code - 존재하지 않는 공고면 404와 ProblemDetail을 반환한다")
    void getAttendanceCode_jobPostNotFound_returnsNotFound() throws Exception {
        login(LOGIN_MEMBER_ID, "EMPLOYER");
        given(codeService.getAttendanceCode(JOB_POST_ID, LOGIN_MEMBER_ID, CodeType.CHECK_IN))
                .willThrow(new JobPostNotFoundException());

        mockMvc.perform(get("/api/job-posts/{jobPostId}/code", JOB_POST_ID)
                        .param("type", "CHECK_IN"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("JOB_POST_NOT_FOUND"));
    }
}
