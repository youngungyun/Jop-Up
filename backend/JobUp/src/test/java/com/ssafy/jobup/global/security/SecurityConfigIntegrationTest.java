package com.ssafy.jobup.global.security;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.AccessTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.JwtCodec;
import com.ssafy.jobup.domain.auth.jwt.JwtProperties;
import com.ssafy.jobup.domain.auth.jwt.JwtTestSupport;
import com.ssafy.jobup.domain.auth.jwt.RefreshTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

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
    private static final String NOTIFICATION_ENDPOINT = "/api/notifications";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private AccessTokenProvider accessTokenProvider;

    @Autowired
    private JwtProperties jwtProperties;

    @Autowired
    private SignupTokenProvider signupTokenProvider;

    @Autowired
    private RefreshTokenProvider refreshTokenProvider;

    @Test
    @DisplayName("/me/** - 유효한 액세스 토큰이면 통과한다")
    void meEndpoint_validToken_isOk() throws Exception {
        String token = accessTokenProvider.create(MEMBER_ID, MemberRole.WORKER);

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
        String expiredToken = expiredTokenProvider().create(MEMBER_ID, MemberRole.WORKER);

        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer " + expiredToken))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.title").value("Expired Token"))
                .andExpect(jsonPath("$.errorCode").value("TOKEN_EXPIRED"));
    }

    /**
     * 권한 상승 회귀 테스트.
     * <p>
     * signup token 은 카카오처럼 숫자 providerUserId 를 subject 로 갖고 role 클레임도 실려 있어서,
     * 용도 검증이 없으면 가입하지 않은 사람이 /signup/verify 만 호출해 얻은 토큰으로
     * 인증을 통과할 수 있다.
     */
    @Test
    @DisplayName("/me/** - signup token을 Bearer로 제시하면 401을 반환한다 (권한 상승 차단)")
    void meEndpoint_signupTokenAsBearer_returnsUnauthorized() throws Exception {
        String signupToken = signupTokenProvider.issue(
                OAuthProvider.KAKAO, "1234567890", "attacker@example.com", MemberRole.EMPLOYER);

        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer " + signupToken))
                .andExpect(status().isUnauthorized())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.title").value("Invalid Token"))
                .andExpect(jsonPath("$.errorCode").value("INVALID_TOKEN"));
    }

    @Test
    @DisplayName("/me/** - refresh token을 Bearer로 제시하면 500이 아니라 401을 반환한다")
    void meEndpoint_refreshTokenAsBearer_returnsUnauthorized() throws Exception {
        String refreshToken = refreshTokenProvider.issue(MEMBER_ID).token();

        mockMvc.perform(get(ME_ENDPOINT).header(HttpHeaders.AUTHORIZATION, "Bearer " + refreshToken))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.errorCode").value("INVALID_TOKEN"));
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

    @Test
    @DisplayName("알림 API - 토큰이 없으면 401을 반환한다")
    void notificationEndpoint_noToken_returnsUnauthorized() throws Exception {
        mockMvc.perform(get(NOTIFICATION_ENDPOINT))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("알림 API - 유효한 액세스 토큰이면 본인 알림을 조회한다")
    void notificationEndpoint_validToken_isOk() throws Exception {
        String token = accessTokenProvider.create(MEMBER_ID, MemberRole.WORKER);

        mockMvc.perform(get(NOTIFICATION_ENDPOINT)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unreadCount").isNumber());
    }

    /**
     * 시계를 액세스 토큰 TTL 보다 더 과거로 고정한 발급자.
     * 같은 secret 을 쓰므로 서명은 유효하고 exp 만 이미 지났다.
     */
    private AccessTokenProvider expiredTokenProvider() {
        var pastClock = JwtTestSupport.fixedClock(
                Instant.now()
                        .minus(jwtProperties.accessToken().expiration())
                        .minusSeconds(60)
        );
        return new AccessTokenProvider(new JwtCodec(jwtProperties, pastClock), jwtProperties);
    }
}
