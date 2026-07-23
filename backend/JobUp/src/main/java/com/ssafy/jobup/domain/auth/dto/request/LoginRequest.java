package com.ssafy.jobup.domain.auth.dto.request;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;

public record LoginRequest(
        OAuthProvider provider,
        String token
) {
}
