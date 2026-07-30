package com.ssafy.jobup.domain.ai.dto;

import com.fasterxml.jackson.annotation.JsonAlias;

import java.util.List;

public record OcrResponse(
        // FastAPI는 snake_case, Spring·Flutter는 camelCase를 사용한다.
        @JsonAlias("certificate_names") List<String> certificateNames
) {
}
