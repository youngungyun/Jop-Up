package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.dto.response.ModuleProfileResponse;
import com.ssafy.jobup.domain.profile.service.ProfileService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Module Profile", description = "모듈형 프로필 통합 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileController {

    private final ProfileService profileService;

    @Operation(summary = "다른 멤버의 모듈형 프로필 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 멤버")
    })
    @GetMapping("/{memberId}")
    public ModuleProfileResponse getModuleProfiles(
            @PathVariable Long memberId
    ) {
        return profileService.getModuleProfiles(memberId);
    }

    @Operation(summary = "자신의 모든 모듈형 프로필 조회(액세스 토큰 필요)")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "조회 성공"),
        @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @GetMapping("/me")
    public ModuleProfileResponse getMyModuleProfiles(
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        return profileService.getMemberModuleProfiles(principal.memberId());
    }
}
