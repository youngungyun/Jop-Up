package com.ssafy.jobup.domain.member.dto.response;

import com.ssafy.jobup.domain.member.entity.Member;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "멤버 정보 응답 DTO")
public record MemberResponse(
        @Schema(description = "이름")
        String name,

        @Schema(description = "이메일")
        String email
) {
    public static MemberResponse fromEntity(Member member) {
        return new MemberResponse(member.getName(), member.getOAuthAccount().getEmail());
    }
}
