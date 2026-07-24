package com.ssafy.jobup.global.security;

import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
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
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

@Component
@RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtProvider jwtProvider;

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
            throw exception;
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

        if (authorization == null || !authorization.startsWith("Bearer ")) {
            return null;
        }
        return authorization.substring("Bearer ".length());
    }

    private Authentication createAuthentication(String accessToken) throws
            ExpiredAccessTokenException,
            InvalidAccessTokenException {
        var claims = jwtProvider.validateAccessToken(accessToken);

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
