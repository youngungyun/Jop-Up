package com.ssafy.jobup.domain.member.controller;

import com.ssafy.jobup.domain.member.dto.request.UpdateMemberInfoRequest;
import com.ssafy.jobup.domain.member.dto.response.MemberResponse;
import com.ssafy.jobup.domain.member.service.MemberService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/member")
@RequiredArgsConstructor
public class MemberController {

    private final MemberService memberService;

    @Operation(summary = "자신의 정보 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @GetMapping("/me")
    public MemberResponse getMyInfo(
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        return memberService.getMyInfo(principal.memberId());
    }

    @Operation(summary = "자신의 멤버 정보 수정(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "수정 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @PutMapping("/me")
    public void updateMemberInfo(
            @RequestBody UpdateMemberInfoRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        memberService.updateMemberInfo(principal.memberId(), request);
    }
}
