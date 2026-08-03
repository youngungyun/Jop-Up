package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.survey.dto.request.WorkerSurveyRequest;
import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import com.ssafy.jobup.domain.survey.service.WorkerSurveyService;
import com.ssafy.jobup.domain.survey.support.SurveyWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.willThrow;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = WorkerSurveyController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(SurveyWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class WorkerSurveyControllerTest extends SurveyWebMvcTestSupport {

    private static final String BODY = """
            {"attendanceRecordId":1,"skipped":false,
             "jobMatchedPosting":true,"finishedOnTime":false,"wasFriendly":true}
            """;

    @MockitoBean
    private WorkerSurveyService workerSurveyService;

    @Test
    @DisplayName("POST /api/survey/worker - 액세스 토큰의 memberId와 요청 본문으로 설문을 저장하고 201을 반환한다")
    void submit_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");

        mockMvc.perform(post("/api/survey/worker")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isCreated());

        ArgumentCaptor<WorkerSurveyRequest> captor = ArgumentCaptor.forClass(WorkerSurveyRequest.class);
        verify(workerSurveyService).submit(eq(LOGIN_MEMBER_ID), captor.capture());
        WorkerSurveyRequest request = captor.getValue();
        assertThat(request.attendanceRecordId()).isEqualTo(1L);
        assertThat(request.skipped()).isFalse();
        assertThat(request.jobMatchedPosting()).isTrue();
        assertThat(request.finishedOnTime()).isFalse();
        assertThat(request.wasFriendly()).isTrue();
    }

    @Test
    @DisplayName("POST /api/survey/worker - 제출할 수 없는 근무면 403과 ProblemDetail을 반환한다")
    void submit_notAllowed_returnsForbidden() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        willThrow(new SurveyNotAllowedException())
                .given(workerSurveyService).submit(eq(LOGIN_MEMBER_ID), any());

        mockMvc.perform(post("/api/survey/worker")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("SURVEY_NOT_ALLOWED"));
    }

    @Test
    @DisplayName("POST /api/survey/worker - 이미 제출한 설문이면 409와 ProblemDetail을 반환한다")
    void submit_alreadySubmitted_returnsConflict() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        willThrow(new SurveyAlreadySubmittedException())
                .given(workerSurveyService).submit(eq(LOGIN_MEMBER_ID), any());

        mockMvc.perform(post("/api/survey/worker")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errorCode").value("SURVEY_ALREADY_SUBMITTED"));
    }

    @Test
    @DisplayName("POST /api/survey/worker - 근무 기록이 없으면 404를 반환한다")
    void submit_recordNotFound_returnsNotFound() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        willThrow(new AttendanceRecordNotFoundException())
                .given(workerSurveyService).submit(eq(LOGIN_MEMBER_ID), any());

        mockMvc.perform(post("/api/survey/worker")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isNotFound());
    }
}
