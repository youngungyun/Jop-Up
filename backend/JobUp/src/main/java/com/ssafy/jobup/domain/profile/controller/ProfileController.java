package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.dto.request.AddMemberExperienceRequest;
import com.ssafy.jobup.domain.profile.dto.request.ModifyIntroductionRequest;
import com.ssafy.jobup.domain.profile.dto.request.RegisterMemberCertificationRequest;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.service.ProfileCertificationService;
import com.ssafy.jobup.domain.profile.service.ProfileExperienceService;
import com.ssafy.jobup.domain.profile.service.ProfileIntroductionService;
import com.ssafy.jobup.domain.profile.service.ProfileService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileController {

    private final ProfileIntroductionService introductionService;
    private final ProfileExperienceService experienceService;
    private final ProfileCertificationService certificationService;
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

    @Operation(summary = "특정 사용자의 자격증 목록 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/certification")
    public List<CertificationResponse> getCertificationList(
            @PathVariable Long memberId) {
        return certificationService.getCertificationList(memberId);
    }

    @Operation(summary = "사용자가 소유한 자격증 추가(액세스 토큰 필요)",
    description = "이미 등록된 자격증이면 409 CONFLICT 리턴")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공"),
            @ApiResponse(responseCode = "409", description = "이미 등록된 자격증")
    })
    @PostMapping("/certification")
    @ResponseStatus(HttpStatus.CREATED)
    public void registerMemberCertification(
            @RequestBody RegisterMemberCertificationRequest request,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        certificationService.registerMemberCertification(
                principal.memberId(), request.certificationId()
        );
    }

    @Operation(summary = "사용자가 소유 등록한 자격증 삭제(액세스 토큰 필요)")
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "삭제 성공"),
        @ApiResponse(responseCode = "404", description = "삭제하려는 자격증 없음")
    })
    @DeleteMapping("/certification/{certificationId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteMemberCertification(
            @PathVariable Long certificationId,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        certificationService.deleteMemberCertification(
                principal.memberId(), certificationId);
    }

    @Operation(summary = "특정 사용자의 경력 목록 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })    @GetMapping("/{memberId}/experience")
    public List<ExperienceResponse> getExperienceList(@PathVariable Long memberId) {
        return experienceService.getExperienceList(memberId);
    }

    @Operation(summary = "사용자의 경력 추가(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공")
    })
    @PostMapping("/experience")
    @ResponseStatus(HttpStatus.CREATED)
    public void addMemberExperience(
            @RequestBody AddMemberExperienceRequest request,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        experienceService.addMemberExperience(
                principal.memberId(), request.details(), request.workMonth()
        );
    }

    @Operation(summary = "사용자가 추가한 경력 삭제(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "204", description = "삭제 성공"),
            @ApiResponse(responseCode = "404", description = "삭제하려는 경력 없음")
    })
    @DeleteMapping("/experience/{experienceId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void removeMemberExperience(
            @PathVariable Long experienceId,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        experienceService.removeMemberExperience(
                principal.memberId(), experienceId);
    }
}
