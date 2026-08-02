package com.ssafy.jobup.domain.wallet.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "멤버의 지갑 응답 DTO")
public record WalletResponse(
        @Schema(description = "현재 가진 금액")
        Long balance
) {
}
