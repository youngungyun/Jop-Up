package com.ssafy.jobup.domain.jobpost.entity;

/**
 * 공고 상태. DB(job_post.status VARCHAR(20) + CHECK)와 값이 1:1로 대응된다.
 * 취소는 행 삭제가 아니라 CANCELED로 상태 전환한다(V1 스키마 주석 참고).
 */
public enum JobPostStatus {
    OPEN,       // 모집 중
    CLOSED,     // 마감(정원 충족 등)
    CANCELED,   // 고용주 취소
    COMPLETED   // 근무 완료
}
