package com.ssafy.jobup.domain.auth.dto.response;

import com.ssafy.jobup.domain.auth.jwt.AuthTokens;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "로그인 성공 응답")
public record LoginResponse (
        @Schema(description = "로그인한 멤버 역할(구인자/구직자)")
        MemberRole role,

        @Schema(description = "발급된 액세스 토큰과 리프레시 토큰")
        AuthTokens tokens
) {
}
