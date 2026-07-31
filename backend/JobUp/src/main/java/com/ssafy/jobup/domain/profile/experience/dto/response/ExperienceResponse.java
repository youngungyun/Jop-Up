package com.ssafy.jobup.domain.profile.experience.dto.response;

import com.ssafy.jobup.domain.profile.experience.entity.ProfileExperience;
import io.swagger.v3.oas.annotations.media.Schema;

@Schema(description = "경력 응답 DTO")
public record ExperienceResponse(

        @Schema(description = "경력 ID")
        Long experienceId,
        @Schema(description = "경력 세부 사항")
        String details,
        @Schema(description = "근무 개월")
        Integer workMonth
) {

    public static ExperienceResponse fromEntity(ProfileExperience experience) {
        return new ExperienceResponse(
                experience.getId(),
                experience.getDetails(),
                experience.getWorkMonth()
        );
    }
}
