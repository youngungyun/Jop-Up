package com.ssafy.jobup.domain.auth.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "기본 정보 수정 요청 DTO")
public record UpdateInfoRequest(
        @Schema(description = "변경할 이름")
        String name
) {
}
