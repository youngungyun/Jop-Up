package com.ssafy.jobup.domain.profile.experience.controller;

import com.ssafy.jobup.domain.profile.experience.dto.request.AddMemberExperienceRequest;
import com.ssafy.jobup.domain.profile.experience.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.experience.service.ProfileExperienceService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@Tag(name = "Profile - Experience", description = "프로필 경력 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileExperienceController {

    private final ProfileExperienceService experienceService;

    @Operation(summary = "내 경력 목록 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @GetMapping("/me/experience")
    public List<ExperienceResponse> getMyExperienceList(
            @AuthenticationPrincipal UserPrincipal principal) {
        return experienceService.getExperienceList(principal.memberId());
    }

    @Operation(summary = "특정 사용자의 경력 목록 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/experience")
    public List<ExperienceResponse> getExperienceList(@PathVariable Long memberId) {
        return experienceService.getExperienceList(memberId);
    }

    @Operation(summary = "내 경력 추가(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰")
    })
    @PostMapping("/me/experience")
    @ResponseStatus(HttpStatus.CREATED)
    public void addMemberExperience(
            @RequestBody AddMemberExperienceRequest request,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        experienceService.addMemberExperience(
                principal.memberId(), request.details(), request.workMonth()
        );
    }

    @Operation(summary = "내가 추가한 경력 삭제(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "204", description = "삭제 성공"),
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰"),
            @ApiResponse(responseCode = "404", description = "삭제하려는 경력 없음")
    })
    @DeleteMapping("/me/experience/{experienceId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void removeMemberExperience(
            @PathVariable Long experienceId,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        experienceService.removeMemberExperience(
                principal.memberId(), experienceId);
    }
}
