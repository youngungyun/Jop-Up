package com.ssafy.jobup.domain.ai.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 프론트가 전달하는 현재 답변과 직전 검색 조건이다. */
public record AgentMessageRequest(
        @NotBlank @Size(max = 4000) String message,
        @NotNull @Valid AgentSearchDraft searchDraft
) {
}
