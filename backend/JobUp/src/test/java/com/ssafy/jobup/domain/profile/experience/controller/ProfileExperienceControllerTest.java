package com.ssafy.jobup.domain.profile.experience.controller;

import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.experience.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.support.ProfileWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = ProfileExperienceController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class ProfileExperienceControllerTest extends ProfileWebMvcTestSupport {

    @MockitoBean
    private ProfileExperienceService experienceService;

    @Test
    @DisplayName("GET /api/profile/me/experience - 액세스 토큰의 memberId로 조회한다")
    void getMyExperienceList_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(experienceService.getExperienceList(LOGIN_MEMBER_ID))
                .willReturn(List.of(new ExperienceResponse(1L, "백엔드 개발", 12)));

        mockMvc.perform(get("/api/profile/me/experience"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].experienceId").value(1))
                .andExpect(jsonPath("$[0].details").value("백엔드 개발"))
                .andExpect(jsonPath("$[0].workMonth").value(12));

        verify(experienceService).getExperienceList(LOGIN_MEMBER_ID);
        verify(experienceService, never()).getExperienceList(OTHER_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/profile/{memberId}/experience - 경로의 memberId로 조회한다")
    void getExperienceList_usesPathMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(experienceService.getExperienceList(OTHER_MEMBER_ID))
                .willReturn(List.of(new ExperienceResponse(2L, "프론트엔드 개발", 6)));

        mockMvc.perform(get("/api/profile/{memberId}/experience", OTHER_MEMBER_ID))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].experienceId").value(2))
                .andExpect(jsonPath("$[0].details").value("프론트엔드 개발"));

        verify(experienceService).getExperienceList(OTHER_MEMBER_ID);
        verify(experienceService, never()).getExperienceList(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("POST /api/profile/me/experience - 액세스 토큰의 memberId로 추가하고 201을 반환한다")
    void addMemberExperience_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(post("/api/profile/me/experience")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"details\":\"백엔드 개발\",\"workMonth\":12}"))
                .andExpect(status().isCreated());

        verify(experienceService).addMemberExperience(LOGIN_MEMBER_ID, "백엔드 개발", 12);
    }

    @Test
    @DisplayName("DELETE /api/profile/me/experience/{experienceId} - 액세스 토큰의 memberId로 삭제하고 204를 반환한다")
    void removeMemberExperience_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(delete("/api/profile/me/experience/{experienceId}", 5L))
                .andExpect(status().isNoContent());

        verify(experienceService).removeMemberExperience(LOGIN_MEMBER_ID, 5L);
    }
}
