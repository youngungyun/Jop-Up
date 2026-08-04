package com.ssafy.jobup.domain.ai.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 프론트가 전달하는 현재 답변과 직전 검색 조건이다. lastQuestion은 직전 응답의 nextQuestion을 그대로 되돌려준 값이다. */
public record AgentMessageRequest(
        @NotBlank @Size(max = 4000) String message,
        @NotNull @Valid AgentSearchDraft searchDraft,
        @Size(max = 200) String lastQuestion
) {
}
