package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.survey.dto.request.EmployerSurveyRequest;
import com.ssafy.jobup.domain.survey.dto.response.EmployerSurveySummaryResponse;
import com.ssafy.jobup.domain.survey.service.EmployerSurveyService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@Tag(name = "Employer Survey", description = "고용주가 작성하는 설문 API")
@RestController
@RequestMapping("/api/survey/employer")
@RequiredArgsConstructor
public class EmployerSurveyController {

    private final EmployerSurveyService employerSurveyService;

    @Operation(summary = "고용주 설문 제출(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "정상 등록")
    })
    @ResponseStatus(HttpStatus.CREATED)
    @PostMapping
    public void submit(
            @RequestBody EmployerSurveyRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        employerSurveyService.submit(principal.memberId(), request);
    }

    @Operation(summary = "구인자의 설문 결과 조회")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping("/{employerId}/summary")
    public EmployerSurveySummaryResponse geySurveySummary(@PathVariable Long employerId) {
        return employerSurveyService.getSurveySummary(employerId);
    }
}
