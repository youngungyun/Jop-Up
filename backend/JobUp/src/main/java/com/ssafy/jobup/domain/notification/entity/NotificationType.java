package com.ssafy.jobup.domain.notification.entity;

/**
 * MVP에서 지원하는 알림 종류이다.
 * DB에는 enum 이름을 문자열로 저장하고, SSE·FCM data payload에도 같은 값을 사용한다.
 */
public enum NotificationType {
    /** 공석이 생겨 대기자에게 시한부 승계 기회를 제안하는 알림 */
    SUCCESSION_OFFER,
    /** 구인자가 공고를 취소하여 확정자와 대기자에게 영향을 알리는 알림 */
    JOB_POST_CANCELED,
    /** 마감이 임박했으나 정원이 부족하여 구인자에게 보내는 경고 */
    UNFILLED_WARNING,
    /** 퇴근 완료 후 근로자·구인자에게 상호 평가 설문을 요청하는 알림 */
    SURVEY_REQUEST,
    /**
     * 대기열 변동(이탈·승격)으로 남은 대기자들의 순번이 바뀌었음을 알리는 신호.
     * 알림이 아니라 화면 갱신 트리거이므로 DB 저장·FCM 없이 SSE로만 나간다.
     */
    QUEUE_UPDATE
}
