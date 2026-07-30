package com.ssafy.jobup.global.security;

import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

/**
 * Security 필터 체인 내부에 {@code addFilterBefore}로 등록된다.
 * <p>
 * {@code @Component}를 붙이면 Spring Boot가 서블릿 필터로도 자동 등록하는데,
 * 그러면 springSecurityFilterChain(order -100)보다 뒤에서 실행되어
 * 인가 검사 시점에 SecurityContext가 비어 있게 된다. 그래서 컴포넌트 스캔 대상이 아니다.
 */
@RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";

    private final AccessTokenVerifier accessTokenVerifier;
    private final AuthenticationEntryPoint authenticationEntryPoint;

    /**
     * 액세스 토큰 검증
     */
    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain) throws ServletException, IOException {
        String accessToken = resolveToken(request);
        try {
            if (accessToken != null) {
                var authentication = createAuthentication(accessToken);

                SecurityContextHolder.getContext()
                        .setAuthentication(authentication);
            }
        } catch (AuthenticationException exception) {
            SecurityContextHolder.clearContext();
            // ExceptionTranslationFilter 는 이 필터보다 뒤에 있어 여기서 던진 예외를 잡지 못한다.
            // 만료/위조 토큰을 일관된 401 ProblemDetail 로 내려주기 위해 직접 호출한다.
            authenticationEntryPoint.commence(request, response, exception);
            return;
        }
        filterChain.doFilter(request, response);
    }

    /**
     * 'Authentication' 헤더에서 액세스 토큰 추출하여 리턴
     * @param request
     * @return
     */
    private String resolveToken(HttpServletRequest request) {
        String authorization = request.getHeader(HttpHeaders.AUTHORIZATION);

        if (authorization == null || !authorization.startsWith(BEARER_PREFIX)) {
            return null;
        }
        return authorization.substring(BEARER_PREFIX.length());
    }

    private Authentication createAuthentication(String accessToken) throws
            ExpiredAccessTokenException,
            InvalidAccessTokenException {
        var claims = accessTokenVerifier.verify(accessToken);

        // role 이 없으면 SimpleGrantedAuthority 가 IllegalArgumentException 을 던지는데
        // 그것은 AuthenticationException 이 아니어서 401 대신 500 이 된다. 여기서 401 로 만든다.
        if (claims.role() == null) {
            throw new InvalidAccessTokenException(accessToken);
        }

        UserPrincipal principal = new UserPrincipal(
                claims.memberId(), claims.role()
        );

        Authentication authentication = new UsernamePasswordAuthenticationToken(
                principal,
                null,
                List.of(new SimpleGrantedAuthority(principal.role()))
        );

        return authentication;
    }
}
