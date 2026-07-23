package com.ssafy.jobup.domain.jobpost.entity;

/**
 * 허용되지 않은 공고 상태 전이를 시도했을 때 발생한다.
 * (예: 이미 취소된 공고를 마감하려는 경우)
 * <p>
 * 클라이언트 화면이 낡아 실제 상태와 어긋날 때 주로 발생하므로,
 * 전역 핸들러에서 409 Conflict로 변환한다.
 */
public class IllegalStateTransitionException extends RuntimeException {

    public IllegalStateTransitionException(JobPostStatus from, JobPostStatus to) {
        super(buildMessage(from, to));
    }

    private static String buildMessage(JobPostStatus from, JobPostStatus to) {
        String reason = switch (from) {
            case CANCELED -> "이미 취소된 공고예요.";
            case COMPLETED -> "이미 완료된 공고예요.";
            default -> "지금은 처리할 수 없는 상태예요.";
        };
        return "%s (%s → %s)".formatted(reason, from, to);
    }
}
