package com.ssafy.jobup.domain.auth.controller;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.LogoutRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.request.VerifyRequest;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Controller → Service → Repository → 실제 DB(MySQL, docker-compose의 db 서비스)까지 태우는
 * 3계층 통합 테스트.
 * <p>
 * Kakao/Naver 등 외부 provider와 실제로 통신하는 지점인 {@link ProviderTokenExtractorManager}만
 * mock으로 대체하고, 그 이후 로직(AuthService, Repository, DB)은 전부 실제 구현을 태운다.
 * <p>
 * 실행 전 {@code docker-compose up}으로 로컬 MySQL이 떠 있어야 한다
 * (src/test/resources/application.properties가 localhost:3306/jobup을 바라봄).
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class AuthControllerIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private MemberRepository memberRepository;

    @Autowired
    private OAuthAccountRepository oAuthAccountRepository;

    @MockitoBean
    private ProviderTokenExtractorManager extractorManager;

    @Test
    @DisplayName("이미 가입된 회원이면 로그인 시 LoginResponse로 access/refresh 토큰을 발급한다")
    void oAuthLogin_existingMember_returnsLoginResponse() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("provider_user_id", "test@example.com"));

        saveExistingMemberWithOAuthAccount(OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tokens.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.tokens.refreshToken").isNotEmpty());
    }

    @Test
    @DisplayName("가입되지 않은 회원이 로그인을 시도하면 404를 반환한다")
    void oAuthLogin_newMember_returns404() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("new_provider_user_id", "new@example.com"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("이미 가입된 회원이 다른 role로 로그인을 시도하면 409를 반환한다")
    void oAuthLogin_roleMismatch_returns409() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("provider_user_id", "test@example.com"));

        saveExistingMemberWithOAuthAccount(OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest(MemberRole.EMPLOYER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isConflict());
    }

    @Test
    @DisplayName("가입되지 않은 회원이면 검증 시 signup token을 반환한다")
    void oAuthVerify_newMember_returnsSignupToken() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("new_provider_user_id", "new@example.com"));

        mockMvc.perform(post("/api/auth/signup/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new VerifyRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.signupToken").isNotEmpty());
    }

    @Test
    @DisplayName("이미 같은 role로 가입된 회원이면 검증 시 409를 반환한다")
    void oAuthVerify_existingMember_returns409() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("provider_user_id", "test@example.com"));

        saveExistingMemberWithOAuthAccount(OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        mockMvc.perform(post("/api/auth/signup/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new VerifyRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isConflict());
    }

    @Test
    @DisplayName("회원가입 성공 시 회원/OAuth 계정이 DB에 저장되고 access/refresh 토큰이 발급된다")
    void oAuthSignup_success_persistsMemberAndReturnsTokens() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("signup_provider_user_id", "signup@example.com"));

        // 1) 가입 전 OAuth 검증 → signup token 발급받기
        String verifyResponseBody = mockMvc.perform(post("/api/auth/signup/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new VerifyRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        String signupToken = objectMapper.readTree(verifyResponseBody).get("signupToken").asString();

        // 2) 발급받은 signup token으로 회원가입 완료
        SignupRequest signupRequest =
                new SignupRequest(signupToken, MemberRole.WORKER, "홍길동", "010-1234-5678");

        mockMvc.perform(post("/api/auth/signup")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(signupRequest)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tokens.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.tokens.refreshToken").isNotEmpty());

        // 3) 실제 DB에 반영됐는지 확인
        assertThat(oAuthAccountRepository.findByProviderAndProviderUserId(
                OAuthProvider.KAKAO, "signup_provider_user_id"))
                .isPresent()
                .get()
                .satisfies(account -> assertThat(account.getEmail()).isEqualTo("signup@example.com"));
    }

    @Test
    @DisplayName("로그아웃 성공 시 refresh token이 revoke되어 이후 refresh 요청은 401을 반환한다")
    void logout_success_revokesRefreshTokenForSubsequentRefresh() throws Exception {
        given(extractorManager.extract(OAuthProvider.KAKAO, "fake-id-token"))
                .willReturn(new ProviderUserInfo("provider_user_id", "test@example.com"));

        saveExistingMemberWithOAuthAccount(OAuthProvider.KAKAO, "provider_user_id", "test@example.com", MemberRole.WORKER);

        String loginResponseBody = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest(MemberRole.WORKER, OAuthProvider.KAKAO, "fake-id-token"))))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        String refreshToken = objectMapper.readTree(loginResponseBody)
                .get("tokens").get("refreshToken").asString();

        mockMvc.perform(post("/api/auth/logout")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LogoutRequest(refreshToken))))
                .andExpect(status().isNoContent());

        mockMvc.perform(post("/api/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new RefreshRequest(refreshToken))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("존재하지 않는 refresh token으로 로그아웃하면 401을 반환한다")
    void logout_unknownToken_returns401() throws Exception {
        mockMvc.perform(post("/api/auth/logout")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LogoutRequest("unknown-refresh-token"))))
                .andExpect(status().isUnauthorized());
    }

    private void saveExistingMemberWithOAuthAccount(
            OAuthProvider provider, String providerUserId, String email, MemberRole role) {
        Member member = Member.builder()
                .role(role)
                .phone("010-9999-9999")
                .name("기존회원")
                .status(MemberStatus.ACTIVE)
                .build();

        // OAuthAccount 생성자가 member.assignOAuthAccount(this)를 호출해 연관관계를 걸어주고,
        // Member의 cascade=PERSIST 설정 덕분에 member만 save해도 함께 저장된다.
        OAuthAccount.builder()
                .member(member)
                .provider(provider)
                .providerUserId(providerUserId)
                .email(email)
                .build();

        memberRepository.save(member);
    }
}
