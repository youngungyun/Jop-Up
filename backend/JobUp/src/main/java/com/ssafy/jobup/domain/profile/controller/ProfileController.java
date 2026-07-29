package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.dto.request.ModifyIntroductionRequest;
import com.ssafy.jobup.domain.profile.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.service.ProfileService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileController {

    private final ProfileIntroductionService introductionService;
    private final ProfileService profileService;

    @Operation(summary = "자기소개 변경 API(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "자기소개 변경 성공")
    })
    @PatchMapping("/introduction")
    public void modifyIntroduction(
            @RequestBody ModifyIntroductionRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        introductionService.modify(principal.memberId(), request.introduction());
    }
}
