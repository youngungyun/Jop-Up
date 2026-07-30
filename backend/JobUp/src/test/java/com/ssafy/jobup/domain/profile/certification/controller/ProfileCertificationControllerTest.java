package com.ssafy.jobup.domain.profile.certification.controller;

import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.certification.entity.VerifyStatus;
import com.ssafy.jobup.domain.profile.certification.service.ProfileCertificationService;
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

@WebMvcTest(controllers = ProfileCertificationController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class ProfileCertificationControllerTest extends ProfileWebMvcTestSupport {

    @MockitoBean
    private ProfileCertificationService certificationService;

    @Test
    @DisplayName("GET /api/profile/me/certification - 액세스 토큰의 memberId로 조회한다")
    void getMyCertificationList_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(certificationService.getCertificationList(LOGIN_MEMBER_ID))
                .willReturn(List.of(new CertificationResponse(10L, "정보처리기사", VerifyStatus.PENDING)));

        mockMvc.perform(get("/api/profile/me/certification"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].certificationId").value(10))
                .andExpect(jsonPath("$[0].name").value("정보처리기사"));

        verify(certificationService).getCertificationList(LOGIN_MEMBER_ID);
        verify(certificationService, never()).getCertificationList(OTHER_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/profile/{memberId}/certification - 경로의 memberId로 조회한다")
    void getCertificationList_usesPathMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(certificationService.getCertificationList(OTHER_MEMBER_ID))
                .willReturn(List.of(new CertificationResponse(20L, "SQLD", VerifyStatus.VERIFIED)));

        mockMvc.perform(get("/api/profile/{memberId}/certification", OTHER_MEMBER_ID))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].certificationId").value(20))
                .andExpect(jsonPath("$[0].name").value("SQLD"));

        verify(certificationService).getCertificationList(OTHER_MEMBER_ID);
        verify(certificationService, never()).getCertificationList(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("POST /api/profile/me/certification - 액세스 토큰의 memberId로 등록하고 201을 반환한다")
    void registerMemberCertification_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(post("/api/profile/me/certification")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"certificationId\":10}"))
                .andExpect(status().isCreated());

        verify(certificationService).registerMemberCertification(LOGIN_MEMBER_ID, 10L);
    }

    @Test
    @DisplayName("DELETE /api/profile/me/certification/{certificationId} - 액세스 토큰의 memberId로 삭제하고 204를 반환한다")
    void deleteMemberCertification_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(delete("/api/profile/me/certification/{certificationId}", 10L))
                .andExpect(status().isNoContent());

        verify(certificationService).deleteMemberCertification(LOGIN_MEMBER_ID, 10L);
    }
}
