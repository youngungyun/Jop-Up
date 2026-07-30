package com.ssafy.jobup.global.security;

import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * SecurityConfig의 인가 규칙과 JwtAuthenticationFilter / JwtAuthenticationEntryPoint 연결을
 * 실제 필터 체인까지 태워서 검증한다.
 * <p>
 * 필터를 Security 체인 밖(서블릿 필터)에 등록하면 인가 검사가 토큰 파싱보다 먼저 일어나
 * 유효한 토큰에도 403이 나온다. 그 회귀를 잡는 것이 이 테스트의 주 목적이다.
 * <p>
 * 실행 전 {@code docker-compose up}으로 로컬 MySQL이 떠 있어야 한다.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class SecurityConfigIntegrationTest {

    private static final Long MEMBER_ID = 1L;
    private static final String ME_ENDPOINT = "/api/profile/me/introduction";
    private static final String PUBLIC_ENDPOINT = "/api/profile/1/introduction";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtProvider jwtProvider;

    @Value("${jwt.secret}")
    private String secret;

    @Test
    @DisplayName("/me/** - 유효한 액세스 토큰이면 통과한다")
    void meEndpoint_validToken_isOk() throws Exception {
        String token = jwtProvider.createAccessToken(MEMBER_ID, MemberRole.WORKER);

        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("/me/** - 토큰이 없으면 401 ProblemDetail을 반환한다")
    void meEndpoint_noToken_returnsUnauthorized() throws Exception {
        mockMvc.perform(get(ME_ENDPOINT))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.title").value("Unauthorized"))
                .andExpect(jsonPath("$.errorCode").value("INVALID_TOKEN"));
    }

    @Test
    @DisplayName("/me/** - 서명이 깨진 토큰이면 401 INVALID_TOKEN을 반환한다")
    void meEndpoint_malformedToken_returnsInvalidToken() throws Exception {
        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer garbage"))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.title").value("Invalid Token"))
                .andExpect(jsonPath("$.errorCode").value("INVALID_TOKEN"));
    }

    @Test
    @DisplayName("/me/** - 만료된 토큰이면 401 TOKEN_EXPIRED를 반환한다")
    void meEndpoint_expiredToken_returnsTokenExpired() throws Exception {
        String expiredToken = expiredTokenProvider().createAccessToken(MEMBER_ID, MemberRole.WORKER);

        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer " + expiredToken))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.title").value("Expired Token"))
                .andExpect(jsonPath("$.errorCode").value("TOKEN_EXPIRED"));
    }

    @Test
    @DisplayName("/{memberId}/** - 공개 경로는 토큰이 없어도 통과한다")
    void publicEndpoint_noToken_isOk() throws Exception {
        mockMvc.perform(get(PUBLIC_ENDPOINT))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("근무 시간 카탈로그는 토큰이 없어도 통과한다")
    void catalogEndpoint_noToken_isOk() throws Exception {
        mockMvc.perform(get("/api/work-time"))
                .andExpect(status().isOk());
    }

    /**
     * 만료 시간을 음수로 준 JwtProvider. 같은 secret 을 쓰므로 서명은 유효하고 exp 만 과거다.
     */
    private JwtProvider expiredTokenProvider() {
        return new JwtProvider(secret, -1000L, -1000L, -1000L);
    }
}
