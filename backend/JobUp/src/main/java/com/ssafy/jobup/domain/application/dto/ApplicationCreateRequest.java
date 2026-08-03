package com.ssafy.jobup.domain.application.dto;

/** 신청 요청. memberId는 인증(JWT) 도입 전 임시. */
public record ApplicationCreateRequest(
        Long jobPostId,
        Long memberId
) {
}
