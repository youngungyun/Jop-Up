package com.ssafy.jobup.domain.auth.dto.request;

import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "회원가입 요청")
public record SignupRequest(
        @Schema(description = "회원가입을 위해 받은 JWT 토큰")
        String signupToken,

        @Schema(description = "구인자 또는 구직자", example = "WORKER")
        MemberRole role,

        @Schema(description = "회원가입 하려는 사용자의 이름", example = "엄준식")
        String name,

        @Schema(description = "회원가입 하려는 사용자의 전화번호", example = "01012345678")
        String phone
) {
}
