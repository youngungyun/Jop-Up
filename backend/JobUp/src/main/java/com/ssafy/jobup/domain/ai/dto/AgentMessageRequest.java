package com.ssafy.jobup.domain.ai.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 프론트가 전달하는 현재 답변과 직전 검색 조건이다. lastQuestion은 직전 응답의 nextQuestion을 그대로 되돌려준 값이다. */
@Schema(description = "AI 에이전트의 다음 대화를 위한 요청입니다. searchDraft와 lastQuestion은 직전 응답 값을 그대로 사용합니다.")
public record AgentMessageRequest(
        @Schema(description = "사용자가 이번에 입력한 답변", example = "3일 이내에 오전 카페 일을 하고 싶어요.")
        @NotBlank @Size(max = 4000) String message,
        @Schema(description = "직전 응답의 searchDraft를 수정하지 않고 그대로 전달")
        @NotNull @Valid AgentSearchDraft searchDraft,
        @Schema(description = "직전 응답의 nextQuestion 값. 첫 답변에도 /start 응답의 값을 전달", example = "어떤 일을 찾고 계세요?")
        @Size(max = 200) String lastQuestion
) {
}
