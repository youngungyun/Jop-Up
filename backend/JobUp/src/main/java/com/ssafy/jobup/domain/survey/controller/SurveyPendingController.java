package com.ssafy.jobup.domain.survey.controller;

import com.ssafy.jobup.domain.survey.dto.response.PendingSurveyResponse;
import com.ssafy.jobup.domain.survey.service.SurveyQueryService;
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

import java.util.List;

@Tag(name = "Survey Pending", description = "평가 대기 설문 조회 API")
@RestController
@RequestMapping("/api/survey/pending")
@RequiredArgsConstructor
public class SurveyPendingController {

    private final SurveyQueryService surveyQueryService;

    @Operation(summary = "내가 아직 작성하지 않은 평가 대기 설문 목록(액세스 토큰 필요)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "조회 성공")
    })
    @GetMapping
    public List<PendingSurveyResponse> pendingSurveys(
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        return surveyQueryService.findPendingSurveys(principal.memberId());
    }
}
