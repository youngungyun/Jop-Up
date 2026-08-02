package com.ssafy.jobup.domain.settlement.controller;

import com.ssafy.jobup.domain.settlement.dto.response.SettlementResponse;
import com.ssafy.jobup.domain.settlement.service.SettlementService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@Tag(name = "Settlement", description = "정산 관련 API")
@RestController
@RequestMapping("/api/settlement")
@RequiredArgsConstructor
public class SettlementController {

    private final SettlementService settlementService;

    @Operation(summary = "자신의 정산 내역 최근 20개 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me")
    public List<SettlementResponse> getMySettlements(
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        return settlementService.getMySettlements(principal.memberId());
    }
}
