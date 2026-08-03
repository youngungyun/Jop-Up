package com.ssafy.jobup.domain.member.controller;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.dto.response.MemberResponse;
import com.ssafy.jobup.domain.member.service.MemberService;
import com.ssafy.jobup.global.security.AccessTokenVerifier;
import com.ssafy.jobup.global.security.UserPrincipal;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = MemberController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(MemberControllerTest.AuthenticationPrincipalResolverConfig.class)
class MemberControllerTest {

    private static final Long LOGIN_MEMBER_ID = 1L;

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private MemberService memberService;

    // SecurityConfig 의 JwtAuthenticationFilter 가 요구하는 의존성
    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    /**
     * @WebMvcTest 슬라이스에는 @AuthenticationPrincipal 을 처리하는
     * AuthenticationPrincipalArgumentResolver 가 등록되지 않는다.
     */
    @TestConfiguration
    @EnableWebSecurity
    public static class AuthenticationPrincipalResolverConfig {
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    @DisplayName("GET /api/member/me - 액세스 토큰의 memberId로 자신의 정보를 조회해 반환한다")
    void getMyInfo_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        given(memberService.getMyInfo(LOGIN_MEMBER_ID)).willReturn(new MemberResponse("홍길동"));

        mockMvc.perform(get("/api/member/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("홍길동"));

        verify(memberService).getMyInfo(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/member/me - 존재하지 않는 회원이면 404와 ProblemDetail을 반환한다")
    void getMyInfo_noSuchMember_returnsNotFound() throws Exception {
        login(LOGIN_MEMBER_ID, "WORKER");
        given(memberService.getMyInfo(LOGIN_MEMBER_ID)).willThrow(new MemberNotFoundException());

        mockMvc.perform(get("/api/member/me"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.title").value("Non-existent Member"));
    }

    private void login(Long memberId, String role) {
        var principal = new UserPrincipal(memberId, role);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(principal, null, List.of())
        );
    }
}
