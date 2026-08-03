package com.ssafy.jobup.domain.settlement.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

import java.time.LocalDate;

@Schema(description = "정산 결과 응답 DTO")
public record SettlementResponse(
        String jobTitle,
        LocalDate workDate,
        Long amount
) {
}
