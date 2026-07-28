package com.ssafy.jobup.domain.auth.dto.request;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "OAuth 인가 후 회원가입 요청 DTO")
public record VerifyRequest(
        @Schema(description = "구인자/구직자")
        MemberRole role,

        @Schema(description = "OAuth 제공자", example = "KAKAO")
        OAuthProvider provider,

        @Schema(description = "OAuth 제공자에게 받은 토큰 (ID Token / Access Token)")
        String token
) {
}
