package com.ssafy.jobup.domain.auth.dto.request;

import com.ssafy.jobup.domain.member.entity.MemberRole;

public record SignupRequest(
        String signupToken,
        MemberRole role,
        String name,
        String phone
) {
}
