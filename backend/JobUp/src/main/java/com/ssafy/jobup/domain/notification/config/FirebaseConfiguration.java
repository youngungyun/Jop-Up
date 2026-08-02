package com.ssafy.jobup.domain.notification.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;

/**
 * Firebase Admin SDK를 초기화하는 운영 환경 전용 설정이다.
 *
 * <p>{@code notification.firebase.enabled=true}일 때만 빈을 생성한다. 로컬 테스트나
 * Firebase를 사용하지 않는 환경에서는 이 설정 자체가 비활성화되므로 애플리케이션을
 * Firebase 인증정보 없이도 실행할 수 있다.</p>
 *
 * <p>운영에서는 서비스 계정 JSON을 소스나 이미지에 포함하지 않고 AWS Secrets Manager에서
 * {@code FIREBASE_SERVICE_ACCOUNT_JSON} 환경변수로 주입한다.</p>
 */
@Configuration
@ConditionalOnProperty(
        name = "notification.firebase.enabled",
        havingValue = "true"
)
public class FirebaseConfiguration {

    /**
     * 전용 이름의 Firebase 앱을 생성한다.
     *
     * <p>서비스 계정 JSON이 명시적으로 주입되면 해당 JSON을 사용하고, 값이 비어 있으면
     * AWS/GCP 실행 환경이 제공하는 Application Default Credentials를 시도한다.</p>
     */
    @Bean(destroyMethod = "delete")
    FirebaseApp notificationFirebaseApp(
            @Value("${notification.firebase.credentials-json:}") String credentialsJson,
            @Value("${notification.firebase.project-id:}") String projectId
    ) throws IOException {
        // 로컬 파일 경로 대신 JSON 문자열 자체를 받아 컨테이너에 비밀 파일을 남기지 않는다.
        GoogleCredentials credentials = credentialsJson.isBlank()
                ? GoogleCredentials.getApplicationDefault()
                : GoogleCredentials.fromStream(new ByteArrayInputStream(
                        credentialsJson.getBytes(StandardCharsets.UTF_8)));

        FirebaseOptions.Builder options = FirebaseOptions.builder()
                .setCredentials(credentials);
        if (!projectId.isBlank()) {
            options.setProjectId(projectId);
        }
        return FirebaseApp.initializeApp(options.build(), "jobup-notification");
    }

    /** Firebase 앱과 연결된 메시징 클라이언트를 발송 게이트웨이에 제공한다. */
    @Bean
    FirebaseMessaging notificationFirebaseMessaging(FirebaseApp notificationFirebaseApp) {
        return FirebaseMessaging.getInstance(notificationFirebaseApp);
    }
}
