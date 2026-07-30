package com.ssafy.jobup.domain.profile.certification.controller;

import com.ssafy.jobup.domain.profile.certification.dto.request.RegisterMemberCertificationRequest;
import com.ssafy.jobup.domain.profile.certification.dto.response.CertificationResponse;
import com.ssafy.jobup.domain.profile.certification.service.ProfileCertificationService;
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

@Tag(name = "Profile - Certification", description = "프로필 자격증 API")
@RestController
@RequestMapping("/api/profile")
@RequiredArgsConstructor
public class ProfileCertificationController {

    private final ProfileCertificationService certificationService;

    @Operation(summary = "내 자격증 목록 조회(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "401", description = "토큰 유효하지 않음")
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
            @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰"),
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

    @Operation(summary = "내가 소유 등록한 자격증 삭제(액세스 토큰 필요)",
    description = "존재하지 않는 자격증이면 404 리턴")
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "삭제 성공"),
        @ApiResponse(responseCode = "401", description = "유효하지 않은 토큰"),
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
}
