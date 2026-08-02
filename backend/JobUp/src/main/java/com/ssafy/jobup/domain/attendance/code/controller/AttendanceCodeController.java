package com.ssafy.jobup.domain.attendance.code.controller;

import com.ssafy.jobup.domain.attendance.code.dto.response.AttendanceCodeResponse;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Attendance Code", description = "출퇴근 코드 API")
@RestController
@RequiredArgsConstructor
public class AttendanceCodeController {

    private final AttendanceCodeService codeService;

    @Operation(summary = "해당 공고의 출/퇴근 코드 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공"),
            @ApiResponse(responseCode = "403", description = "자신이 만든 공고가 아님"),
            @ApiResponse(responseCode = "404", description = "존재하지 않는 공고")
    })
    @GetMapping("/api/job-posts/{jobPostId}/code")
    public AttendanceCodeResponse getAttendanceCode(
            @PathVariable Long jobPostId,
            @RequestParam("type") CodeType type,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        return codeService.getAttendanceCode(jobPostId, principal.memberId(), type);
    }
}
