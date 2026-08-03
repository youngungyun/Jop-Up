package com.ssafy.jobup.domain.trust.controller;

import com.ssafy.jobup.domain.trust.support.TrustWebMvcTestSupport;
import com.ssafy.jobup.domain.trust.dto.response.TrustScoreResponse;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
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

@WebMvcTest(controllers = TrustScoreController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(TrustWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class TrustScoreControllerTest extends TrustWebMvcTestSupport {

    @MockitoBean
    private TrustScoreService trustScoreService;

    @Test
    @DisplayName("GET /api/trust/score/me - 액세스 토큰의 memberId로 신뢰 점수를 조회해 반환한다")
    void getMyTrustScore_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        given(trustScoreService.getMyTrustScore(LOGIN_MEMBER_ID))
                .willReturn(new TrustScoreResponse(42));

        mockMvc.perform(get("/api/trust/score/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.trustScore").value(42));

        verify(trustScoreService).getMyTrustScore(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/trust/score/me - 신뢰 점수가 없으면 404와 ProblemDetail을 반환한다")
    void getMyTrustScore_notFound_returnsNotFound() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        given(trustScoreService.getMyTrustScore(LOGIN_MEMBER_ID))
                .willThrow(new TrustScoreNotFoundException(LOGIN_MEMBER_ID));

        mockMvc.perform(get("/api/trust/score/me"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("TRUST_SCORE_NOT_FOUND"));
    }
}
