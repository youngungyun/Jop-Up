package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.survey.dto.request.WorkerSurveyRequest;
import com.ssafy.jobup.domain.survey.service.WorkerSurveyService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@Tag(name = "Worker Survey", description = "근로자가 작성하는 설문 API")
@RestController
@RequestMapping("/api/survey/worker")
@RequiredArgsConstructor
public class WorkerSurveyController {

    private final WorkerSurveyService workerSurveyService;

    @Operation(summary = "퇴근 후 설문 제출(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "등록 성공")
    })
    @ResponseStatus(HttpStatus.CREATED)
    @PostMapping
    public void submitWorkerSurvey(
            @RequestBody WorkerSurveyRequest request,
            @AuthenticationPrincipal UserPrincipal principal
            ) {
        workerSurveyService.submit(principal.memberId(), request);
    }
}
