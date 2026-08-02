package com.ssafy.jobup.domain.ai.controller;

import com.ssafy.jobup.domain.ai.dto.AgentMessageRequest;
import com.ssafy.jobup.domain.ai.dto.AgentMessageResponse;
import com.ssafy.jobup.domain.ai.service.AiAgentService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 프론트의 AI 에이전트 요청을 인증하고 FastAPI에 전달한다. */
@RestController
@RequestMapping("/api/ai/agent")
@RequiredArgsConstructor
@Tag(name = "AI 에이전트", description = "프로필 기반 일자리 조건 수집 API")
public class AiAgentController {

    private final AiAgentService aiAgentService;

    @Operation(summary = "AI 에이전트 시작", description = "로그인 회원의 관심 지역과 모듈형 프로필을 반영한 첫 질문을 반환합니다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "에이전트 시작 성공"),
            @ApiResponse(responseCode = "401", description = "액세스 토큰이 없거나 유효하지 않음"),
            @ApiResponse(responseCode = "502", description = "FastAPI 에이전트 서비스 호출 실패"),
            @ApiResponse(responseCode = "504", description = "FastAPI 에이전트 응답 시간 초과")
    })
    @PostMapping("/start")
    public AgentMessageResponse start(@AuthenticationPrincipal UserPrincipal principal) {
        return aiAgentService.start(principal.memberId());
    }

    @Operation(summary = "AI 에이전트 답변 전달", description = "사용자 답변과 직전 검색 초안을 바탕으로 다음 질문 또는 공고 목록 이동 신호를 반환합니다.")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "대화 처리 성공"),
            @ApiResponse(responseCode = "401", description = "액세스 토큰이 없거나 유효하지 않음"),
            @ApiResponse(responseCode = "502", description = "FastAPI 에이전트 서비스 호출 실패"),
            @ApiResponse(responseCode = "504", description = "FastAPI 에이전트 응답 시간 초과")
    })
    @PostMapping("/messages")
    public AgentMessageResponse message(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody AgentMessageRequest request) {
        return aiAgentService.message(principal.memberId(), request);
    }
}
