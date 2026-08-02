package com.ssafy.jobup.domain.notification.push;

import com.ssafy.jobup.domain.notification.dto.NotificationResponse;

/**
 * 알림 서비스가 특정 푸시 공급자 구현에 의존하지 않도록 분리한 외부 발송 포트이다.
 * 현재 구현은 Firebase Cloud Messaging이지만 호출부는 Firebase SDK 타입을 알 필요가 없다.
 */
public interface PushNotificationGateway {

    /** 회원에게 연결된 모든 기기로 동일한 알림을 전송한다. */
    void send(Long memberId, NotificationResponse notification);
}
