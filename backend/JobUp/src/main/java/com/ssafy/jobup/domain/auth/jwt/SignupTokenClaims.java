package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;

public record SignupTokenClaims(
        OAuthProvider provider,
        String providerUserId,
        String email
) {
}
