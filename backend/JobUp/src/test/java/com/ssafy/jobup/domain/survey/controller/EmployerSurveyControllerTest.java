package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.survey.dto.request.EmployerSurveyRequest;
import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import com.ssafy.jobup.domain.survey.service.EmployerSurveyService;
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

@WebMvcTest(controllers = EmployerSurveyController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(SurveyWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class EmployerSurveyControllerTest extends SurveyWebMvcTestSupport {

    private static final String BODY = """
            {"attendanceRecordId":1,"skipped":false,
             "workedDiligently":true,"wouldRehire":false,"arrivedOnTime":true}
            """;

    @MockitoBean
    private EmployerSurveyService employerSurveyService;

    @Test
    @DisplayName("POST /api/survey/employer - 액세스 토큰의 memberId와 요청 본문으로 설문을 저장하고 201을 반환한다")
    void submit_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID, "EMPLOYER");

        mockMvc.perform(post("/api/survey/employer")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isCreated());

        ArgumentCaptor<EmployerSurveyRequest> captor = ArgumentCaptor.forClass(EmployerSurveyRequest.class);
        verify(employerSurveyService).submit(eq(LOGIN_MEMBER_ID), captor.capture());
        EmployerSurveyRequest request = captor.getValue();
        assertThat(request.attendanceRecordId()).isEqualTo(1L);
        assertThat(request.skipped()).isFalse();
        assertThat(request.workedDiligently()).isTrue();
        assertThat(request.wouldRehire()).isFalse();
        assertThat(request.arrivedOnTime()).isTrue();
    }

    @Test
    @DisplayName("POST /api/survey/employer - 제출할 수 없는 근무면 403과 ProblemDetail을 반환한다")
    void submit_notAllowed_returnsForbidden() throws Exception {
        login(LOGIN_MEMBER_ID, "EMPLOYER");
        willThrow(new SurveyNotAllowedException())
                .given(employerSurveyService).submit(eq(LOGIN_MEMBER_ID), any());

        mockMvc.perform(post("/api/survey/employer")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("SURVEY_NOT_ALLOWED"));
    }

    @Test
    @DisplayName("POST /api/survey/employer - 이미 제출한 설문이면 409와 ProblemDetail을 반환한다")
    void submit_alreadySubmitted_returnsConflict() throws Exception {
        login(LOGIN_MEMBER_ID, "EMPLOYER");
        willThrow(new SurveyAlreadySubmittedException())
                .given(employerSurveyService).submit(eq(LOGIN_MEMBER_ID), any());

        mockMvc.perform(post("/api/survey/employer")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(BODY))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errorCode").value("SURVEY_ALREADY_SUBMITTED"));
    }
}
