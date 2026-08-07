package com.ssafy.jobup.domain.ai.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;

/** FastAPI가 정리한 대화 응답을 프론트에 그대로 전달하는 DTO다. */
@Schema(description = "AI 에이전트 응답입니다. 다음 /messages 호출에 필요한 상태와 화면 이동 신호를 함께 반환합니다.")
public record AgentMessageResponse(
        @Schema(description = "채팅 화면에 표시할 AI 답변") String reply,
        @Schema(description = "누적 검색 조건. 다음 요청에 그대로 전달") AgentSearchDraft searchDraft,
        @Schema(description = "아직 수집하지 못한 필수 조건", example = "[\"jobKeywords\", \"workDate\"]") List<String> missingFields,
        @Schema(description = "다음에 표시할 질문. readyToSearch가 true이면 null") String nextQuestion,
        @Schema(description = "다음 질문 아래에 표시할 빠른 선택 예시") List<String> exampleAnswers,
        @Schema(description = "필수 조건 수집 완료 여부") boolean readyToSearch,
        @Schema(description = "CONTINUE_CONVERSATION이면 대화 유지, SHOW_JOB_RESULTS이면 공고 목록 화면으로 이동", example = "CONTINUE_CONVERSATION") String nextAction
) {
}
