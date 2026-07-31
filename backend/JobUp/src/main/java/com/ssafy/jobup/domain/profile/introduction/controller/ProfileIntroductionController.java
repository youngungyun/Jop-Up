package com.ssafy.jobup.domain.profile.introduction.controller;

import com.ssafy.jobup.domain.profile.introduction.dto.request.ModifyIntroductionRequest;
import com.ssafy.jobup.domain.profile.introduction.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.introduction.service.ProfileIntroductionService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Profile - Introduction", description = "프로필 자기소개 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileIntroductionController {

    private final ProfileIntroductionService introductionService;

    @Operation(summary = "내 자기소개 수정(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "자기소개 변경 성공")
    })
    @PatchMapping("/me/introduction")
    public void modifyIntroduction(
            @RequestBody ModifyIntroductionRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        introductionService.modify(principal.memberId(), request.introduction());
    }

    @Operation(summary = "내 자기소개 조회(액세스 토큰 필요)",
    description = "최초 입력 전에는 빈 문자열을 리턴한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me/introduction")
    public IntroductionResponse getMyIntroduction(
            @AuthenticationPrincipal UserPrincipal principal) {
        return introductionService.getIntroduction(principal.memberId());
    }

    @Operation(summary = "특정 사용자의 자기소개 조회",
    description = "해당 사용자가 자기소개를 입력하지 않았으면 빈 문자열을 리턴한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/introduction")
    public IntroductionResponse getIntroduction(@PathVariable Long memberId) {
        return introductionService.getIntroduction(memberId);
    }
}
