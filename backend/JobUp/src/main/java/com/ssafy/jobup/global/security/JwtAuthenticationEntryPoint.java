package com.ssafy.jobup.global.security;

import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;
import tools.jackson.databind.ObjectMapper;

import java.io.IOException;

@Component
@RequiredArgsConstructor
public class JwtAuthenticationEntryPoint implements AuthenticationEntryPoint {

    private final ObjectMapper mapper;

    /**
     * 인증 예외 받아 401 UNAUTHORIZED 응답
     */
    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response, AuthenticationException authException) throws IOException, ServletException {

        var problemDetail = ProblemDetail.forStatus(HttpStatus.UNAUTHORIZED);

        if (authException instanceof ExpiredAccessTokenException) {
            problemDetail.setTitle("Expired Token");
            problemDetail.setDetail("Token is expired.");
            problemDetail.setProperty("errorCode", "TOKEN_EXPIRED");
        } else if (authException instanceof InvalidAccessTokenException) {
            problemDetail.setTitle("Invalid Token");
            problemDetail.setDetail("Token is invalud.");
            problemDetail.setProperty("errorCode", "INVALID_TOKEN");
        } else {
            problemDetail.setTitle("Unauthorized");
            problemDetail.setDetail("Authorization is failed.");
            problemDetail.setProperty("errorCode", "INVALID_TOKEN");
        }

        response.setStatus(problemDetail.getStatus());
        response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        mapper.writeValue(response.getWriter(), problemDetail);
    }
}
