package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;

public record SignupTokenClaims(
        OAuthProvider provider,
        String providerUserId,
        String email,
        MemberRole role
) {
}
