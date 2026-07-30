package com.ssafy.jobup.domain.auth.controller;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.LogoutRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.request.VerifyRequest;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.dto.response.VerifyResponse;
import com.ssafy.jobup.domain.auth.service.AuthSessionService;
import com.ssafy.jobup.domain.auth.service.OAuthLoginService;
import com.ssafy.jobup.domain.auth.service.OAuthSignupService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@Tag(name = "Auth", description = "로그인/회원가입, 토큰 관련 API")
@RequestMapping("/api/auth")
@RestController
@RequiredArgsConstructor
public class AuthController {

    private final OAuthLoginService loginService;
    private final OAuthSignupService signupService;
    private final AuthSessionService sessionService;

    @Operation(summary = "OAuth 로그인",
            description = """
                    이미 등록된 회원이면 JWT 토큰 발급.
                    없는 회원이면 404 리턴
                    """)
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "인증 성공 혹은 회원가입 필요"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 회원")
    })
    @PostMapping("/login")
    public LoginResponse oAuthLogin(@RequestBody LoginRequest request) {
        return loginService.login(request);
    }

    @Operation(summary = "OAuth 토큰 검증하여 회원가입 여부 결정")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "검증 성공. 추가 정보 요청"),
            @ApiResponse(responseCode = "401", description = "검증 실패. 유효하지 않은 토큰임")
    })
    @PostMapping("/signup/verify")
    public VerifyResponse oAuthVerify(@RequestBody VerifyRequest request) {
        return signupService.verify(request);
    }

    @Operation(summary = "OAuth 회원가입")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "회원가입 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 signup token"),
            @ApiResponse(responseCode = "409", description = "이미 가입된 회원")
    })
    @PostMapping("/signup")
    @ResponseStatus(HttpStatus.CREATED)
    public SignupResponse oAuthSignUp(@RequestBody SignupRequest request) {
        return signupService.signup(request);
    }

    @Operation(summary = "액세스 토큰 재발급",
        description = "리프레시 토큰을 이용하여 액세스 토큰 재발급")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "재발급 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 리프레시 토큰")
    })
    @PostMapping("/refresh")
    public RefreshResponse refresh(@RequestBody RefreshRequest request) {
        return sessionService.refresh(request);
    }

    @Operation(summary = "로그아웃",
            description = "리프레시 토큰을 폐기하여 재발급을 차단한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "204", description = "로그아웃 처리 완료")
    })
    @PostMapping("/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logout(@RequestBody LogoutRequest request) {
        sessionService.logout(request);
    }


}
