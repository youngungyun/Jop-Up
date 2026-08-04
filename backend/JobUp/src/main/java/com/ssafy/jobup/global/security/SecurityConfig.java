package com.ssafy.jobup.global.security;

import jakarta.servlet.DispatcherType;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

/**
 * ⚠️ 아직 과도기 상태다.
 * <p>
 * 프로필({@code /api/profile/me/**})만 인증을 요구하고 나머지는 열어둔다.
 * 공고 등 다른 도메인은 담당자가 인증을 붙일 때 {@code anyRequest().authenticated()}로
 * 전환하고 공개 경로를 명시하는 방식으로 정리해야 한다.
 */
@Configuration
@RequiredArgsConstructor
public class SecurityConfig {

    private final AccessTokenVerifier accessTokenVerifier;
    private final AuthenticationEntryPoint entryPoint;

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        return http
                // 토큰 기반 REST API에는 CSRF가 필요 없다.
                // 끄지 않으면 permitAll이어도 POST/PUT/DELETE가 403으로 막힌다.
                .csrf(csrf -> csrf.disable())
                .httpBasic(basic -> basic.disable())
                .formLogin(form -> form.disable())
                .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth ->
                        auth.dispatcherTypeMatchers(DispatcherType.ASYNC, DispatcherType.ERROR).permitAll()
                            .requestMatchers("/api/profile/me/**").authenticated()
                            .requestMatchers("/api/ai/**").authenticated()
                            .requestMatchers("/api/member/me/**").authenticated()
                            .requestMatchers("/api/ai/agent/**").authenticated()
                            .requestMatchers("/api/device-tokens/**").authenticated()
                            .requestMatchers("/api/notifications/**").authenticated()
                            .requestMatchers(HttpMethod.GET, "/api/job-posts/*/code").hasAuthority("EMPLOYER")
                            .requestMatchers(HttpMethod.GET, "/api/wallet/me", "/api/settlement/me").hasAuthority("WORKER")
                            .requestMatchers(HttpMethod.POST, "/api/attendance").hasAuthority("WORKER")
                                .requestMatchers(HttpMethod.GET, "/api/trust/score/me").hasAuthority("WORKER")
                                .requestMatchers(HttpMethod.POST, "/api/survey/worker").hasAuthority("WORKER")
                                .requestMatchers(HttpMethod.POST, "/api/survey/employer").hasAuthority("EMPLOYER")
                                // 마이페이지는 지갑·신뢰점수를 함께 내려주는데, 이 둘은 가입 시
                                // WORKER에게만 만들어진다. EMPLOYER를 통과시키면 조회에서 터진다.
                                .requestMatchers("/api/mypage").hasAuthority("WORKER")
                                .requestMatchers("/api/record/me/**").hasAuthority("WORKER")
                            .anyRequest().permitAll())
                .addFilterBefore(new JwtAuthenticationFilter(accessTokenVerifier, entryPoint),
                        UsernamePasswordAuthenticationFilter.class)
                // 인증 실패 시 401 ProblemDetail로 응답한다. (기본값은 403)
                .exceptionHandling(handling -> handling
                        .authenticationEntryPoint(entryPoint))
                .build();
    }
}
