package com.ssafy.jobup.domain.member.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "멤버 정보 수정 요청 DTO")
public record UpdateMemberInfoRequest(
        @Schema(description = "수정할 이름")
        String name
) {
}
