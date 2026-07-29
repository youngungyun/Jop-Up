package com.ssafy.jobup.domain.auth.controller;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.response.AuthResult;
import com.ssafy.jobup.domain.auth.dto.response.RefreshResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import com.ssafy.jobup.domain.auth.service.AuthService;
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

    private final AuthService authService;

    @Operation(summary = "OAuth 로그인",
            description = """
                    이미 등록된 회원이면 JWT 토큰 발급.
                    그렇지 않으면 회원 가입용 토큰을 반환하여 추가 정보 요청
                    """)
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "인증 성공 혹은 회원가입 필요"),
            @ApiResponse(responseCode = "400", description = "유효하지 않은 토큰"),
            @ApiResponse(responseCode = "500", description = "서버 또는 인가 서버에 문제 발생")
    })
    @PostMapping("/login")
    public AuthResult oAuthLogin(@RequestBody LoginRequest request)
    throws OAuthException {
        return authService.loginIfExistingMember(request);
    }

    @Operation(summary = "OAuth 회원가입",
            description = """
                    회원가입 성공시 JWT 토큰 발급
                    """)
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "회원가입 성공"),
            @ApiResponse(responseCode = "409", description = "이미 존재하는 전화번호")
    })
    @PostMapping("/signup")
    @ResponseStatus(HttpStatus.CREATED)
    public SignupResponse oAuthSignUp(@RequestBody SignupRequest request)
    throws OAuthException {
        return authService.signup(request);
    }

    @Operation(summary = "액세스 토큰 재발급",
        description = "리프레시 토큰을 이용하여 액세스 토큰 재발급")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "재발급 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 리프레시 토큰")
    })
    @PostMapping("/refresh")
    public RefreshResponse refresh(@RequestBody RefreshRequest request) {
        return authService.refresh(request);
    }
}
