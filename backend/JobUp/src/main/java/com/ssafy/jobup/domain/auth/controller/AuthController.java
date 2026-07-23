package com.ssafy.jobup.domain.auth.controller;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.response.AuthResult;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.oauth.exception.OAuthException;
import com.ssafy.jobup.domain.auth.service.AuthService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RequestMapping("/api/auth")
@RestController
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/oauth/login")
    public AuthResult oAuthLogin(@RequestBody LoginRequest request)
    throws OAuthException {
        return authService.loginIfExistingMember(request);
    }

    @PostMapping("/oauth/signup")
    public SignupResponse oAuthSignUp(@RequestBody SignupRequest request)
    throws OAuthException {
        return authService.signup(request);
    }
}
