package com.ssafy.jobup.domain.profile.support;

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
 * 프로필 컨트롤러 슬라이스 테스트가 공통으로 필요한 설정.
 *
 * <p>컨트롤러를 기능별로 쪼개면서 각 테스트가 같은 세 가지 뒤처리를 반복해야 했다 —
 * principal 리졸버 등록, 보안 컨텍스트 주입/정리, 필터가 요구하는 빈 목킹.
 * 슬라이스마다 복사하지 않도록 여기 모아 둔다.
 */
public abstract class ProfileWebMvcTestSupport {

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
     * 등록하지 않으면 UserPrincipal 이 모델 어트리뷰트로 바인딩되어 memberId 가 null 이 된다.
     *
     * <p>중첩 @TestConfiguration 은 테스트 클래스에 직접 선언된 것만 자동 감지되고
     * 상위 클래스에서는 상속되지 않는다. 그래서 각 슬라이스 테스트가
     * {@code @Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)} 로
     * 명시해 준다.
     */
    @TestConfiguration
    @EnableWebSecurity
    public static class AuthenticationPrincipalResolverConfig {
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    /**
     * @AuthenticationPrincipal 은 SecurityContextHolder 에서 principal 을 꺼내므로
     * 필터 없이도 컨텍스트에 직접 인증 정보를 넣어주면 된다.
     */
    protected void login(Long memberId) {
        var principal = new UserPrincipal(memberId, "WORKER");
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(principal, null, List.of())
        );
    }
}
