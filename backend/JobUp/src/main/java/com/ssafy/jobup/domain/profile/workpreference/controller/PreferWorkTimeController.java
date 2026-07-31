package com.ssafy.jobup.domain.profile.workpreference.controller;

import com.ssafy.jobup.domain.profile.workpreference.dto.request.ModifyPreferWorkTimeRequest;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.service.PreferWorkTimeService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@Tag(name = "Profile - PreferWorkTime", description = "프로필 선호 근무 시간 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class PreferWorkTimeController {

    private final PreferWorkTimeService preferWorkTimeService;

    @Operation(summary = "내가 선호하는 근무 시간 조회(액세스 토큰 필요)",
    description = "선택하지 않은 항목까지 필요하면 GET /api/work-time 과 조합한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @GetMapping("/me/work-time")
    public List<WorkTimeResponse> getMyPreferWorkTimeList(
            @AuthenticationPrincipal UserPrincipal principal) {
        return preferWorkTimeService.getPreferWorkTimeList(principal.memberId());
    }

    @Operation(summary = "선호 근무 시간 수정(액세스 토큰 필요)",
    description = "전달한 ID 목록으로 전부 교체한다. 빈 목록이면 전체 해제된다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "수정 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
})
    @PutMapping("/me/work-time")
    public void modifyPreferWorkTime(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestBody ModifyPreferWorkTimeRequest request
    ) {
        preferWorkTimeService.modifyPreferWorkTime(
                principal.memberId(), request.workTimeIds()
        );
    }

    @Operation(summary = "특정 사용자가 선호하는 근무 시간 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/work-time")
    public List<WorkTimeResponse> getPreferWorkTimeList(@PathVariable Long memberId) {
        return preferWorkTimeService.getPreferWorkTimeList(memberId);
    }
}
