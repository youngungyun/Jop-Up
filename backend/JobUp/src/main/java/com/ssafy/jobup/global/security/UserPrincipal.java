package com.ssafy.jobup.global.security;

public record UserPrincipal(
        Long memberId,
        String role
) {}
