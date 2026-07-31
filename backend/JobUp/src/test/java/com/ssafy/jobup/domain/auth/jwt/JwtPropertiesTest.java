package com.ssafy.jobup.domain.auth.jwt;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;

import java.time.Duration;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * 중첩 record 바인딩이 조용히 null 을 만들지 않는지 확인한다.
 * <p>
 * 프로퍼티 키(jwt.access-token.expiration)는 리팩터링 전과 동일하고,
 * Duration 의 기본 단위가 밀리초이므로 7200000 은 2시간으로 바인딩되어야 한다.
 */
class JwtPropertiesTest {

    @Test
    @DisplayName("밀리초 값이 Duration으로 바인딩된다")
    void bindsMillisecondValuesAsDuration() {
        new ApplicationContextRunner()
                .withUserConfiguration(TestConfig.class)
                .withPropertyValues(
                        "jwt.secret=some-secret",
                        "jwt.access-token.expiration=7200000",
                        "jwt.refresh-token.expiration=15552000000",
                        "jwt.signup-token.expiration=1800000"
                )
                .run(context -> {
                    JwtProperties properties = context.getBean(JwtProperties.class);

                    assertThat(properties.secret()).isEqualTo("some-secret");
                    assertThat(properties.accessToken().expiration()).isEqualTo(Duration.ofHours(2));
                    assertThat(properties.refreshToken().expiration()).isEqualTo(Duration.ofDays(180));
                    assertThat(properties.signupToken().expiration()).isEqualTo(Duration.ofMinutes(30));
                });
    }

    @EnableConfigurationProperties(JwtProperties.class)
    static class TestConfig {
    }
}
