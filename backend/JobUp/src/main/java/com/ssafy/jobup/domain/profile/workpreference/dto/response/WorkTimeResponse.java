package com.ssafy.jobup.domain.profile.workpreference.dto.response;

import com.ssafy.jobup.domain.profile.workpreference.entity.WorkTime;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "근무 시간 응답 DTO")
public record WorkTimeResponse(
        @Schema(description = "근무 시간 ID")
        Long workTimeId,
        @Schema(description = "근무 시간 코드")
        String code,
        @Schema(description = "근무 시간 세부 내용")
        String details
) {

    /**
     * 엔티티 → 응답 변환을 여기에 두는 이유: 와이어 포맷을 아는 지점을 한 곳으로 모아
     * 서비스가 조회·수정 흐름에만 집중하게 한다. 다른 도메인의 응답 DTO 도 같은 관례를 쓴다.
     */
    public static WorkTimeResponse fromEntity(WorkTime workTime) {
        return new WorkTimeResponse(
                workTime.getId(),
                workTime.getCode(),
                workTime.getDetails()
        );
    }
}
