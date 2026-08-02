package com.ssafy.jobup.domain.notification.push;

import com.google.firebase.messaging.BatchResponse;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.MulticastMessage;
import com.google.firebase.messaging.SendResponse;
import com.ssafy.jobup.domain.notification.dto.NotificationResponse;
import com.ssafy.jobup.domain.notification.service.DeviceTokenService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/**
 * Firebase Admin SDK를 사용해 회원의 모든 기기에 푸시 알림을 보내는 구현체이다.
 *
 * <p>메시지에는 Android가 백그라운드·종료 상태에서 시스템 알림을 표시할 수 있도록
 * notification(title/body)을 넣고, 알림 클릭 후 화면 이동과 앱 내부 모델 생성을 위해
 * data payload도 함께 넣는다.</p>
 *
 * <p>토큰이나 Firebase 인증정보는 로그에 출력하지 않는다. FCM이 토큰 만료를 의미하는
 * UNREGISTERED를 반환하면 해당 토큰을 DB에서 삭제하여 이후 발송 비용과 오류를 줄인다.</p>
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class FirebasePushNotificationGateway implements PushNotificationGateway {

    /** FCM sendEachForMulticast가 한 요청에서 허용하는 최대 등록 토큰 수이다. */
    private static final int FCM_MULTICAST_LIMIT = 500;

    private final ObjectProvider<FirebaseMessaging> firebaseMessagingProvider;
    private final DeviceTokenService deviceTokenService;

    /**
     * 회원의 토큰을 모두 조회해 FCM 제한 단위로 나누어 전송한다.
     * Firebase 빈이 없으면 기능 비활성 환경으로 보고 조용히 종료한다.
     */
    @Override
    public void send(Long memberId, NotificationResponse notification) {
        FirebaseMessaging firebaseMessaging = firebaseMessagingProvider.getIfAvailable();
        if (firebaseMessaging == null) {
            log.debug("FCM delivery is disabled. memberId={}, notificationId={}",
                    memberId, notification.notificationId());
            return;
        }

        List<String> tokens = deviceTokenService.getTokens(memberId);
        // 한 회원이 500개를 초과하는 기기를 보유하더라도 FCM 요청 제한을 넘지 않게 분할한다.
        for (int start = 0; start < tokens.size(); start += FCM_MULTICAST_LIMIT) {
            int end = Math.min(start + FCM_MULTICAST_LIMIT, tokens.size());
            sendBatch(firebaseMessaging, tokens.subList(start, end), notification);
        }
    }

    private void sendBatch(
            FirebaseMessaging firebaseMessaging,
            List<String> tokens,
            NotificationResponse notification
    ) {
        if (tokens.isEmpty()) {
            return;
        }

        MulticastMessage message = MulticastMessage.builder()
                // 백그라운드·종료 상태에서는 Android가 이 notification payload를 직접 표시한다.
                .setNotification(com.google.firebase.messaging.Notification.builder()
                        .setTitle(notification.title())
                        .setBody(notification.body())
                        .build())
                // 앱이 메시지를 처리하거나 사용자가 눌렀을 때 필요한 식별 정보이다.
                .putAllData(data(notification))
                .addAllTokens(tokens)
                .build();

        try {
            BatchResponse response = firebaseMessaging.sendEachForMulticast(message);
            // 개별 토큰별 응답을 원래 토큰 순서와 대응해 만료 토큰을 정리한다.
            removeExpiredTokens(tokens, response.getResponses());
            if (response.getFailureCount() > 0) {
                log.warn("Some FCM messages failed. notificationId={}, failures={}",
                        notification.notificationId(), response.getFailureCount());
            }
        } catch (FirebaseMessagingException exception) {
            log.warn("FCM batch delivery failed. notificationId={}, errorCode={}",
                    notification.notificationId(), exception.getMessagingErrorCode());
        }
    }

    /**
     * FCM data payload는 문자열 값만 허용하므로 식별자와 시간을 문자열로 변환한다.
     * title/body는 notification payload에 이미 포함되어 중복 전송하지 않는다.
     */
    private java.util.Map<String, String> data(NotificationResponse notification) {
        java.util.Map<String, String> data = new java.util.HashMap<>();
        data.put("notificationId", notification.notificationId().toString());
        data.put("type", notification.type().name());
        if (notification.jobPostId() != null) {
            data.put("jobPostId", notification.jobPostId().toString());
        }
        if (notification.expiresAt() != null) {
            data.put("expiresAt", notification.expiresAt().toString());
        }
        return data;
    }

    /**
     * FCM 응답 중 앱 삭제·토큰 갱신 등으로 더 이상 유효하지 않은 토큰을 찾아 제거한다.
     * 일시적인 네트워크 오류나 서버 오류는 토큰 만료가 아니므로 삭제하지 않는다.
     */
    private void removeExpiredTokens(List<String> tokens, List<SendResponse> responses) {
        List<String> expired = new ArrayList<>();
        for (int index = 0; index < responses.size(); index++) {
            SendResponse response = responses.get(index);
            // 응답 목록은 요청 토큰 목록과 같은 순서이므로 index로 만료 토큰을 찾을 수 있다.
            if (!response.isSuccessful()
                    && response.getException() != null
                    && response.getException().getMessagingErrorCode() == MessagingErrorCode.UNREGISTERED) {
                expired.add(tokens.get(index));
            }
        }
        expired.forEach(deviceTokenService::removeInvalidToken);
        if (!expired.isEmpty()) {
            log.info("Removed {} expired FCM device token(s).", expired.size());
        }
    }
}
