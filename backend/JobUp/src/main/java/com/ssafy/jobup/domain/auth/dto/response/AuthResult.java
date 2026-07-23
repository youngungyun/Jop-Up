package com.ssafy.jobup.domain.auth.dto.response;

public sealed interface AuthResult
        permits LoginResponse, SignupRequiredResponse {
}
