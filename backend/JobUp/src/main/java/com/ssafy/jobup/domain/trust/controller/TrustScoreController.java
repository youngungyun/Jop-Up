package com.ssafy.jobup.domain.trust.controller;

import com.ssafy.jobup.domain.trust.dto.response.TrustScoreResponse;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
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

@Tag(name = "Trust Score", description = "근로자 신뢰 점수 관련 API")
@RestController
@RequestMapping("/api/trust/score")
@RequiredArgsConstructor
public class TrustScoreController {

    private final TrustScoreService trustScoreService;

    @Operation(summary = "자신의 신뢰 점수 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "404", description = "신뢰 점수가 존재하지 않음")
    })
    @GetMapping("/me")
    public TrustScoreResponse getMyTrustScore(
            @AuthenticationPrincipal UserPrincipal principal
    ) throws TrustScoreNotFoundException {
        return trustScoreService.getMyTrustScore(principal.memberId());
    }
}
