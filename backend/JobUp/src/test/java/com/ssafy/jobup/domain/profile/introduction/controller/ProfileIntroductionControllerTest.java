package com.ssafy.jobup.domain.profile.introduction.controller;

import com.ssafy.jobup.domain.profile.introduction.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.introduction.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.support.ProfileWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = ProfileIntroductionController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class ProfileIntroductionControllerTest extends ProfileWebMvcTestSupport {

    @MockitoBean
    private ProfileIntroductionService introductionService;

    @Test
    @DisplayName("GET /api/profile/me/introduction - 액세스 토큰의 memberId로 조회한다")
    void getMyIntroduction_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(introductionService.getIntroduction(LOGIN_MEMBER_ID))
                .willReturn(new IntroductionResponse("내 자기소개"));

        mockMvc.perform(get("/api/profile/me/introduction"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.introduction").value("내 자기소개"));

        verify(introductionService).getIntroduction(LOGIN_MEMBER_ID);
        verify(introductionService, never()).getIntroduction(OTHER_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/profile/{memberId}/introduction - 경로의 memberId로 조회한다")
    void getIntroduction_usesPathMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(introductionService.getIntroduction(OTHER_MEMBER_ID))
                .willReturn(new IntroductionResponse("남의 자기소개"));

        mockMvc.perform(get("/api/profile/{memberId}/introduction", OTHER_MEMBER_ID))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.introduction").value("남의 자기소개"));

        verify(introductionService).getIntroduction(OTHER_MEMBER_ID);
        verify(introductionService, never()).getIntroduction(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/profile/me/introduction - 최초 입력 전이면 빈 문자열을 그대로 내려준다")
    void getMyIntroduction_neverWritten_returnsEmptyString() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(introductionService.getIntroduction(LOGIN_MEMBER_ID))
                .willReturn(new IntroductionResponse(""));

        mockMvc.perform(get("/api/profile/me/introduction"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.introduction").value(""));
    }

    @Test
    @DisplayName("PATCH /api/profile/me/introduction - 액세스 토큰의 memberId로 수정한다")
    void modifyIntroduction_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(patch("/api/profile/me/introduction")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"introduction\":\"수정된 자기소개\"}"))
                .andExpect(status().isOk());

        verify(introductionService).modify(LOGIN_MEMBER_ID, "수정된 자기소개");
    }
}
