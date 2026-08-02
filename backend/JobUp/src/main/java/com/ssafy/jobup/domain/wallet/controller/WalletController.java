package com.ssafy.jobup.domain.wallet.controller;

import com.ssafy.jobup.domain.wallet.dto.response.WalletResponse;
import com.ssafy.jobup.domain.wallet.exception.WalletNotFoundException;
import com.ssafy.jobup.domain.wallet.service.WalletService;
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

@Tag(name = "Wallet", description = "근로자 지갑 관련 API")
@RestController
@RequestMapping("/api/wallet")
@RequiredArgsConstructor
public class WalletController {

    private final WalletService walletService;

    @Operation(summary = "자신의 소유 금액 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "500", description = "지갑 없음(서버 문제)")
    })
    @GetMapping("/me")
    public WalletResponse getMyBalance(
            @AuthenticationPrincipal UserPrincipal principal
            ) throws WalletNotFoundException {
        return walletService.getMyBalance(principal.memberId());
    }
}
