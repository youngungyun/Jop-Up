package com.ssafy.jobup.domain.survey.dto.request;


import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "고용주의 설문 생성 요청 DTO")
public record EmployerSurveyRequest(
        @Schema(description = "근무 기록 ID")
        Long attendanceRecordId,
        @Schema(description = "설문 스킵 여부")
        boolean skipped,
        @Schema(description = "작업을 성실히 했는지 (스킵했으면 null)")
        Boolean workedDiligently,
        @Schema(description = "다시 고용할 생각이 있는지 (스킵했으면 null)")
        Boolean wouldRehire,
        @Schema(description = "제 시간에 출근했는지 (스킵했으면 (null)")
        Boolean arrivedOnTime
) {
}
