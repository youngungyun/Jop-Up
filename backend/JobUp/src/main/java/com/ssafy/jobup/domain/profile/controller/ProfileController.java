package com.ssafy.jobup.domain.profile.controller;

import com.ssafy.jobup.domain.profile.dto.request.AddMemberExperienceRequest;
import com.ssafy.jobup.domain.profile.dto.request.ModifyIntroductionRequest;
import com.ssafy.jobup.domain.profile.dto.request.ModifyPreferWorkConditionRequest;
import com.ssafy.jobup.domain.profile.dto.request.ModifyPreferWorkTimeRequest;
import com.ssafy.jobup.domain.profile.dto.request.RegisterMemberCertificationRequest;
import com.ssafy.jobup.domain.profile.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.dto.response.ExperienceResponse;
import com.ssafy.jobup.domain.profile.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.service.*;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Tag(name = "Profile", description = "프로필 조회 관련 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileController {

    private final ProfileIntroductionService introductionService;
    private final ProfileExperienceService experienceService;
    private final ProfileCertificationService certificationService;
    private final WorkTimeService workTimeService;
    private final WorkConditionService workConditionService;
    private final ProfileService profileService;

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

    @Operation(summary = "내 자격증 목록 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me/certification")
    public List<CertificationResponse> getMyCertificationList(
            @AuthenticationPrincipal UserPrincipal principal) {
        return certificationService.getCertificationList(principal.memberId());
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

    @Operation(summary = "내가 소유한 자격증 추가(액세스 토큰 필요)",
    description = "이미 등록된 자격증이면 409 CONFLICT 리턴")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공"),
            @ApiResponse(responseCode = "409", description = "이미 등록된 자격증")
    })
    @PostMapping("/me/certification")
    @ResponseStatus(HttpStatus.CREATED)
    public void registerMemberCertification(
            @RequestBody RegisterMemberCertificationRequest request,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        certificationService.registerMemberCertification(
                principal.memberId(), request.certificationId()
        );
    }

    @Operation(summary = "내가 소유 등록한 자격증 삭제(액세스 토큰 필요)")
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "삭제 성공"),
        @ApiResponse(responseCode = "404", description = "삭제하려는 자격증 없음")
    })
    @DeleteMapping("/me/certification/{certificationId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteMemberCertification(
            @PathVariable Long certificationId,
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        certificationService.deleteMemberCertification(
                principal.memberId(), certificationId);
    }

    @Operation(summary = "내 경력 목록 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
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
            @ApiResponse(responseCode = "201", description = "등록 성공")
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

    @Operation(summary = "내가 선호하는 근무 시간 조회(액세스 토큰 필요)",
    description = "선택하지 않은 항목까지 필요하면 GET /api/work-time 과 조합한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me/work-time")
    public List<WorkTimeResponse> getMyPreferWorkTimeList(
            @AuthenticationPrincipal UserPrincipal principal) {
        return workTimeService.getPreferWorkTimeList(principal.memberId());
    }

    @Operation(summary = "선호 근무 시간 수정(액세스 토큰 필요)",
    description = "전달한 ID 목록으로 전부 교체한다. 빈 목록이면 전체 해제된다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "수정 성공")
    })
    @PutMapping("/me/work-time")
    public void modifyPreferWorkTime(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestBody ModifyPreferWorkTimeRequest request
    ) {
        workTimeService.modifyPreferWorkTime(
                principal.memberId(), request.workTimeIds()
        );
    }

    @Operation(summary = "특정 사용자가 선호하는 근무 시간 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/work-time")
    public List<WorkTimeResponse> getPreferWorkTimeList(@PathVariable Long memberId) {
        return workTimeService.getPreferWorkTimeList(memberId);
    }

    @Operation(summary = "내가 선호하는 근무 조건 조회(액세스 토큰 필요)",
    description = "선택하지 않은 항목까지 필요하면 GET /api/work-condition 과 조합한다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me/work-condition")
    public List<WorkConditionResponse> getMyPreferWorkConditionList(
            @AuthenticationPrincipal UserPrincipal principal) {
        return workConditionService.getPreferWorkConditionList(principal.memberId());
    }

    @Operation(summary = "선호 근무 조건 수정(액세스 토큰 필요)",
    description = "전달한 ID 목록으로 전부 교체한다. 빈 목록이면 전체 해제된다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "수정 성공")
    })
    @PutMapping("/me/work-condition")
    public void modifyPreferWorkCondition(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestBody ModifyPreferWorkConditionRequest request
    ) {
        workConditionService.modifyPreferWorkCondition(
                principal.memberId(), request.workConditionIds()
        );
    }

    @Operation(summary = "특정 사용자가 선호하는 근무 조건 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{memberId}/work-condition")
    public List<WorkConditionResponse> getPreferWorkConditionList(@PathVariable Long memberId) {
        return workConditionService.getPreferWorkConditionList(memberId);
    }
}
