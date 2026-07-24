package com.ssafy.jobup.domain.jobpost.entity;

/**
 * 근무가 이미 시작된 공고를 취소하려 할 때 발생한다.
 * 그 시점부터는 취소가 아니라 정산·노쇼 처리의 영역이다.
 * <p>
 * 전역 핸들러에서 409 Conflict로 변환한다.
 */
public class JobPostCancelNotAllowedException extends RuntimeException {

    public JobPostCancelNotAllowedException() {
        super("근무가 시작된 공고는 취소할 수 없어요.");
    }
}
