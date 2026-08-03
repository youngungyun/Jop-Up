package com.ssafy.jobup.domain.attendance.support;

import com.ssafy.jobup.global.security.AccessTokenVerifier;
import com.ssafy.jobup.global.security.UserPrincipal;
import org.junit.jupiter.api.AfterEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

/**
 * attendance 컨트롤러 슬라이스 테스트가 공통으로 필요한 설정.
 * {@code profile.support.ProfileWebMvcTestSupport}와 같은 형태를 따른다.
 */
public abstract class AttendanceWebMvcTestSupport {

    protected static final Long LOGIN_MEMBER_ID = 1L;
    protected static final Long OTHER_MEMBER_ID = 2L;

    @Autowired
    protected MockMvc mockMvc;

    // SecurityConfig 의 JwtAuthenticationFilter 가 요구하는 의존성
    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    /**
     * @WebMvcTest 슬라이스에는 @AuthenticationPrincipal 을 처리하는
     * AuthenticationPrincipalArgumentResolver 가 등록되지 않는다.
     */
    @TestConfiguration
    @EnableWebSecurity
    public static class AuthenticationPrincipalResolverConfig {
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    protected void login(Long memberId) {
        login(memberId, "WORKER");
    }

    protected void login(Long memberId, String role) {
        var principal = new UserPrincipal(memberId, role);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(principal, null, List.of())
        );
    }
}
