package com.ssafy.jobup.domain.jobpost.dto;

import java.time.LocalDateTime;

/**
 * 공고 수정 요청 (F05). 확정 인원·상태·작성자는 수정 대상이 아니라 포함하지 않는다.
 */
public record JobPostUpdateRequest(
        String title,
        String description,
        Integer pay,
        LocalDateTime workStartAt,
        LocalDateTime workEndAt,
        LocalDateTime applicationDeadline,
        Integer recruitCount
) {
}
