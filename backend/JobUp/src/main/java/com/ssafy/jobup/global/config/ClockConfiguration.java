package com.ssafy.jobup.global.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Clock;

/**
 * 시간을 주입 가능한 협력자로 만든다.
 * 테스트에서 {@code Clock.fixed(...)} 로 대체하면 만료 같은 시간 의존 동작을 결정적으로 검증할 수 있다.
 */
@Configuration
public class ClockConfiguration {

    @Bean
    public Clock clock() {
        return Clock.systemUTC();
    }
}
