package com.ssafy.jobup.domain.auth.dto.request;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "OAuth 인증 후 로그인 요청")
public record LoginRequest(
        @Schema(description = "구인자/구직자")
        MemberRole role,

        @Schema(description = "OAuth 제공자", example = "KAKAO")
        OAuthProvider provider,

        @Schema(description = "제공자로부터 발급받은 토큰(access, id)")
        String token
) {
}
