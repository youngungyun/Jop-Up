package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.global.security.AccessTokenVerifier;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.entity.VerifyStatus;
import com.ssafy.jobup.domain.profile.service.ProfileCertificationService;
import com.ssafy.jobup.domain.profile.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.service.ProfileService;
import com.ssafy.jobup.domain.profile.service.WorkConditionService;
import com.ssafy.jobup.domain.profile.service.WorkTimeService;
import com.ssafy.jobup.global.security.UserPrincipal;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = ProfileController.class)
@AutoConfigureMockMvc(addFilters = false)
class ProfileControllerTest {

    private static final Long LOGIN_MEMBER_ID = 1L;
    private static final Long OTHER_MEMBER_ID = 2L;

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ProfileIntroductionService introductionService;

    @MockitoBean
    private ProfileExperienceService experienceService;

    @MockitoBean
    private ProfileCertificationService certificationService;

    @MockitoBean
    private WorkTimeService workTimeService;

    @MockitoBean
    private WorkConditionService workConditionService;

    @MockitoBean
    private ProfileService profileService;

    // SecurityConfig 의 JwtAuthenticationFilter 가 요구하는 의존성
    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    /**
     * @WebMvcTest 슬라이스에는 @AuthenticationPrincipal 을 처리하는
     * AuthenticationPrincipalArgumentResolver 가 등록되지 않는다.
     * 등록하지 않으면 UserPrincipal 이 모델 어트리뷰트로 바인딩되어 memberId 가 null 이 된다.
     */
    @TestConfiguration
    @EnableWebSecurity
    static class AuthenticationPrincipalResolverConfig {
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    // ----- 자기소개 -----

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

    // ----- 자격증 조회 -----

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

    // ----- 경력 조회 -----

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

    /**
     * @AuthenticationPrincipal 은 SecurityContextHolder 에서 principal 을 꺼내므로
     * 필터 없이도 컨텍스트에 직접 인증 정보를 넣어주면 된다.
     */
    private void login(Long memberId) {
        var principal = new UserPrincipal(memberId, "WORKER");
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(principal, null, List.of())
        );
    }
}
