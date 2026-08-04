package com.ssafy.jobup.domain.jobpost.exception;

/** 동일한 자격증을 필수와 우대에 함께 지정한 경우 발생합니다. */
public class JobPostConditionInvalidException extends RuntimeException {

    public JobPostConditionInvalidException() {
        super("같은 자격증을 필수와 우대 조건에 동시에 지정할 수 없습니다.");
    }
}
