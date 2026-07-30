package com.ssafy.jobup.global.security;

import com.ssafy.jobup.global.security.exception.AuthenticationError;
import com.ssafy.jobup.global.security.exception.AuthenticationErrorSource;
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

        // 예외가 스스로 응답 표현을 알고 있다. 타입 분기가 아니라 기본값 처리용 instanceof 다.
        AuthenticationError error = (authException instanceof AuthenticationErrorSource source)
                ? source.authenticationError()
                : AuthenticationError.UNKNOWN;

        var problemDetail = ProblemDetail.forStatus(HttpStatus.UNAUTHORIZED);
        problemDetail.setTitle(error.getTitle());
        problemDetail.setDetail(error.getDetail());
        problemDetail.setProperty("errorCode", error.getErrorCode());

        response.setStatus(problemDetail.getStatus());
        response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        mapper.writeValue(response.getWriter(), problemDetail);
    }
}
