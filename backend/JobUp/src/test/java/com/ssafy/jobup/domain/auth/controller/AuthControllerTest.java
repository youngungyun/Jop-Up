package com.ssafy.jobup.domain.auth.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupRequiredResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.exception.DuplicatePhoneException;
import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InternalProviderException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import com.ssafy.jobup.domain.auth.service.AuthService;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(controllers = AuthController.class)
@AutoConfigureMockMvc(addFilters = false)
class AuthControllerTest {

    @Autowired
    private MockMvc mockMvc;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @MockitoBean
    private AuthService authService;

    @MockitoBean
    private JwtProvider jwtProvider;

    @Test
    @DisplayName("로그인 - 기존 회원이면 LoginResponse와 200 반환")
    void oAuthLogin_existingMember_returnsLoginResponse() throws Exception {
        var request = new LoginRequest(OAuthProvider.KAKAO, "token");
        var response = new LoginResponse(true, new AuthTokens("access-token", "refresh-token"));
        given(authService.loginIfExistingMember(request)).willReturn(response);

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isSigned").value(true))
                .andExpect(jsonPath("$.tokens.accessToken").value("access-token"))
                .andExpect(jsonPath("$.tokens.refreshToken").value("refresh-token"));
    }

    @Test
    @DisplayName("로그인 - 미가입 회원이면 SignupRequiredResponse와 200 반환")
    void oAuthLogin_newMember_returnsSignupRequiredResponse() throws Exception {
        var request = new LoginRequest(OAuthProvider.NAVER, "token");
        var response = new SignupRequiredResponse(false, "signup-token");
        given(authService.loginIfExistingMember(request)).willReturn(response);

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isSigned").value(false))
                .andExpect(jsonPath("$.signupToken").value("signup-token"));
    }

    @Test
    @DisplayName("로그인 - InvalidTokenException 발생 시 401과 ProblemDetail 반환")
    void oAuthLogin_invalidToken_returns401() throws Exception {
        var request = new LoginRequest(OAuthProvider.KAKAO, "bad-token");
        given(authService.loginIfExistingMember(request))
                .willThrow(new InvalidTokenException("bad-token"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.title").value("Invalid Token"))
                .andExpect(jsonPath("$.detail").value("유효하지 않은 토큰입니다."));
    }

    @Test
    @DisplayName("로그인 - InternalProviderException 발생 시 500과 ProblemDetail 반환")
    void oAuthLogin_internalProviderError_returns500() throws Exception {
        var request = new LoginRequest(OAuthProvider.KAKAO, "token");
        given(authService.loginIfExistingMember(request))
                .willThrow(new InternalProviderException("provider down"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isInternalServerError())
                .andExpect(jsonPath("$.title").value("OAuth Provider Error"))
                .andExpect(jsonPath("$.detail").value("서버에 문제가 발생했습니다."));
    }

    @Test
    @DisplayName("로그인 - 알 수 없는 OAuthException 발생 시 400과 ProblemDetail 반환")
    void oAuthLogin_genericOAuthException_returns400() throws Exception {
        var request = new LoginRequest(OAuthProvider.KAKAO, "token");
        given(authService.loginIfExistingMember(request))
                .willThrow(new OAuthException("unknown error"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("OAuth Error"))
                .andExpect(jsonPath("$.detail").value("알 수 없는 에러가 발생했습니다."));
    }

    @Test
    @DisplayName("회원가입 - 성공 시 SignupResponse와 200 반환")
    void oAuthSignUp_success_returnsSignupResponse() throws Exception {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동", "010-1234-5678");
        var response = new SignupResponse(new AuthTokens("access-token", "refresh-token"));
        given(authService.signup(request)).willReturn(response);

        mockMvc.perform(post("/api/auth/signup")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tokens.accessToken").value("access-token"))
                .andExpect(jsonPath("$.tokens.refreshToken").value("refresh-token"));
    }

    @Test
    @DisplayName("회원가입 - 이미 존재하는 전화번호면 409와 ProblemDetail 반환")
    void oAuthSignUp_duplicatePhone_returns409() throws Exception {
        var request = new SignupRequest("signup-token", MemberRole.WORKER, "홍길동", "010-1234-5678");
        given(authService.signup(request))
                .willThrow(new DuplicatePhoneException());

        mockMvc.perform(post("/api/auth/signup")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.title").value("Duplicate Phone"))
                .andExpect(jsonPath("$.detail").value("이미 가입된 전화번호입니다."));
    }

    @Test
    @DisplayName("회원가입 - 유효하지 않은 signupToken이면 400과 ProblemDetail 반환")
    void oAuthSignUp_invalidSignupToken_returns400() throws Exception {
        var request = new SignupRequest("invalid-token", MemberRole.WORKER, "홍길동", "010-1234-5678");
        given(authService.signup(request))
                .willThrow(new OAuthException("invalid signup token"));

        mockMvc.perform(post("/api/auth/signup")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("OAuth Error"));
    }

    @Test
    @DisplayName("액세스 토큰 재발급 - 유효한 refresh token이면 RefreshResponse와 200 반환")
    void refresh_validToken_returnsRefreshResponse() throws Exception {
        var request = new RefreshRequest("refresh-token");
        var response = new RefreshResponse("new-access-token");
        given(authService.refresh(request)).willReturn(response);

        mockMvc.perform(post("/api/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").value("new-access-token"));
    }

    @Test
    @DisplayName("액세스 토큰 재발급 - 유효하지 않은 refresh token이면 401과 ProblemDetail 반환")
    void refresh_invalidToken_returns401() throws Exception {
        var request = new RefreshRequest("invalid-refresh-token");
        given(authService.refresh(request))
                .willThrow(new InvalidTokenException("invalid-refresh-token"));

        mockMvc.perform(post("/api/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.title").value("Invalid Token"))
                .andExpect(jsonPath("$.detail").value("유효하지 않은 토큰입니다."));
    }
}
