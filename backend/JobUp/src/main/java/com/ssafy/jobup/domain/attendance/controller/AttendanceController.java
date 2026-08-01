package com.ssafy.jobup.domain.attendance.controller;

import com.ssafy.jobup.domain.attendance.service.AttendanceService;
import com.ssafy.jobup.domain.attendance.dto.request.AttendanceRequest;
import com.ssafy.jobup.domain.attendance.dto.response.AttendanceResultResponse;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Attendance", description = "출/퇴근 관련 API")
@RestController
@RequestMapping("/api/attendance")
@RequiredArgsConstructor
public class AttendanceController {

    private final AttendanceService attendanceService;

    @Operation(summary = "코드에 따라 출/퇴근 처리(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "정상 처리됨"),
            @ApiResponse(responseCode = "400", description = "코드가 유효하지 않음"),
            @ApiResponse(responseCode = "404", description = "현재 근무에 기록이 존재하지 않음"),
            @ApiResponse(responseCode = "409", description = """
                    1. 퇴근 이후 출근 시도
                    2. 출근 없이 퇴근 시도
                    3. 이미 노쇼 상태에서 출/퇴근 시도
                    """)
    })
    @PostMapping
    public AttendanceResultResponse attendance(
            @RequestBody AttendanceRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        return attendanceService.attendance(principal.memberId(), request.code());
    }
}
