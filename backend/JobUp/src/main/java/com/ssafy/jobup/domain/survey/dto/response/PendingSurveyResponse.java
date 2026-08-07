package com.ssafy.jobup.domain.survey.dto.response;

import com.ssafy.jobup.domain.survey.entity.SurveyRole;
import io.swagger.v3.oas.annotations.media.Schema;

import java.time.Instant;

@Schema(description = "평가 대기 설문 한 건")
public record PendingSurveyResponse(
        @Schema(description = "설문 제출에 사용할 근무 기록 ID")
        Long attendanceRecordId,

        @Schema(description = "근무 공고 ID")
        Long jobPostId,

        @Schema(description = "근무 공고 제목")
        String jobTitle,

        @Schema(description = "작성할 설문 종류(WORKER=구인자 평가, EMPLOYER=근로자 평가)")
        SurveyRole role,

        @Schema(description = "응답 마감 시각(이후 미응답은 자동 최고점 처리)")
        Instant deadline
) {
}
