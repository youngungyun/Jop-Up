package com.ssafy.jobup.global.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

/**
 * ⚠️ 임시 파일 — 커밋하지 말 것. 테스트 끝나면 삭제한다.
 * <p>
 * spring-boot-starter-security가 의존성에 들어오면서 기본 설정으로 모든 요청이 401이 되어,
 * 공고 API·Swagger 테스트가 불가능해졌다. 인증(F01)이 구현되기 전까지만 전부 열어둔다.
 * <p>
 * 정식 SecurityConfig는 인증 담당(윤영웅)이 작성하며, 그때 이 파일은 제거한다.
 */
@Configuration
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        return http
                // 토큰 기반 REST API에는 CSRF가 필요 없다.
                // 끄지 않으면 permitAll이어도 POST/PUT/DELETE가 403으로 막힌다.
                .csrf(csrf -> csrf.disable())
                .httpBasic(basic -> basic.disable())
                .formLogin(form -> form.disable())
                .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth.anyRequest().permitAll())
                .build();
    }
}
