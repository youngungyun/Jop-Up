package com.ssafy.jobup.domain.attendance.record;

import com.ssafy.jobup.domain.attendance.record.dto.response.WorkCountSummaryResponse;
import com.ssafy.jobup.domain.attendance.record.service.AttendanceRecordService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "Attendance Record", description = "근무 기록 관련 API")
@RestController
@RequestMapping("/api/record")
@RequiredArgsConstructor
public class AttendanceRecordController {

    private final AttendanceRecordService recordService;

    @Operation(description = """
            자신의 근무 횟수 요약 조회(액세스 토큰 필요).
            완료 비율은 completedWorkCount / workCount 로 계산한다.
            workCount가 0이면 근무 이력이 없는 것이므로 비율을 표시하지 않는다.
            """)
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/me/summary")
    public WorkCountSummaryResponse getMyWorkCountSummary(
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        return recordService.getWorkCountSummary(principal.memberId());
    }
}
