package com.ssafy.jobup.domain.survey.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근로자의 설문 생성 요청 DTO")
public record WorkerSurveyRequest(
        @Schema(description = "근무 기록 ID")
        Long attendanceRecordId,
        @Schema(description = "설문 스킵 여부")
        boolean skipped,
        @Schema(description = "공고와 일치하는 작업이었는지 (스킵했으면 null)")
        Boolean jobMatchedPosting,
        @Schema(description = "제 시간에 근무가 끝났는지 (스킵했으면 null)")
        Boolean finishedOnTime,
        @Schema(description = "고용주가 친절했는지 (스킵했으면 null)")
        Boolean wasFriendly
) {
}
