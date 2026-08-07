package com.ssafy.jobup.domain.ai.controller;

import com.ssafy.jobup.domain.ai.dto.AgentMessageRequest;
import com.ssafy.jobup.domain.ai.dto.AgentMessageResponse;
import com.ssafy.jobup.domain.ai.service.AiAgentService;
import com.ssafy.jobup.global.security.UserPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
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
@SecurityRequirement(name = "bearerAuth")
@Tag(
        name = "AI 에이전트",
        description = """
                프론트는 FastAPI가 아닌 이 API만 호출합니다. Swagger의 Authorize에 access token을 입력한 뒤,
                화면 진입 시 /start를 한 번 호출하고 이후 사용자 답변마다 /messages를 호출하세요.
                /messages 요청에는 직전 응답의 searchDraft와 nextQuestion 값을 각각 searchDraft, lastQuestion으로 그대로 전달합니다.
                nextAction이 SHOW_JOB_RESULTS이면 searchDraft를 검색 화면으로 넘겨 공고 목록을 조회합니다.
                """
)
public class AiAgentController {

    private final AiAgentService aiAgentService;

    @Operation(
            summary = "AI 에이전트 시작",
            description = """
                    AI 화면에 처음 진입할 때 호출합니다. 요청 본문은 없으며 로그인한 회원의 JWT에서 회원을 식별합니다.
                    Spring이 관심 지역·경력·검증 자격증·선호 근무 조건을 자동으로 읽어 AI 컨텍스트로 전달합니다.
                    응답의 reply를 표시하고, searchDraft와 nextQuestion을 로컬 대화 상태에 저장하세요.
                    """
    )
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

    @Operation(
            summary = "AI 에이전트 답변 전달",
            description = """
                    사용자가 답변을 입력할 때마다 호출합니다. message에는 새 답변을 넣고,
                    searchDraft와 lastQuestion에는 직전 응답의 값을 그대로 넣습니다.
                    응답의 nextQuestion과 exampleAnswers로 다음 입력 UI를 구성하세요.
                    nextAction이 SHOW_JOB_RESULTS이면 대화를 종료하고 searchDraft 조건으로 공고 목록 화면으로 이동하세요.
                    """
    )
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
