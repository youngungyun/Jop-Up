package com.ssafy.jobup.global.security;

import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.AuthenticationException;
import tools.jackson.databind.ObjectMapper;

import jakarta.servlet.ServletException;

import java.io.IOException;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * EntryPoint 는 예외가 스스로 알려주는 표현 정보를 그대로 내려주기만 한다.
 * Spring 컨텍스트도 DB도 필요 없다.
 */
class JwtAuthenticationEntryPointTest {

    private final JwtAuthenticationEntryPoint entryPoint =
            new JwtAuthenticationEntryPoint(new ObjectMapper());

    @Test
    @DisplayName("만료된 액세스 토큰 - 401과 TOKEN_EXPIRED 반환")
    void commence_expiredAccessToken_returnsTokenExpired() throws IOException, ServletException {
        MockHttpServletResponse response = commence(new ExpiredAccessTokenException("expired-token"));

        assertThat(response.getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED.value());
        assertThat(response.getContentType()).isEqualTo(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        assertThat(response.getContentAsString())
                .contains("\"title\":\"Expired Token\"")
                .contains("\"errorCode\":\"TOKEN_EXPIRED\"");
    }

    @Test
    @DisplayName("유효하지 않은 액세스 토큰 - 401과 INVALID_TOKEN 반환")
    void commence_invalidAccessToken_returnsInvalidToken() throws IOException, ServletException {
        MockHttpServletResponse response = commence(new InvalidAccessTokenException("bad-token"));

        assertThat(response.getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED.value());
        assertThat(response.getContentAsString())
                .contains("\"title\":\"Invalid Token\"")
                .contains("\"errorCode\":\"INVALID_TOKEN\"");
    }

    @Test
    @DisplayName("AuthenticationErrorSource를 구현하지 않은 예외 - UNKNOWN 기본값 사용")
    void commence_unknownAuthenticationException_fallsBackToUnknown() throws IOException, ServletException {
        AuthenticationException unknown = new AuthenticationException("토큰 없음") {
        };

        MockHttpServletResponse response = commence(unknown);

        assertThat(response.getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED.value());
        assertThat(response.getContentAsString())
                .contains("\"title\":\"Unauthorized\"")
                .contains("\"detail\":\"Authorization is failed.\"")
                .contains("\"errorCode\":\"INVALID_TOKEN\"");
    }

    @Test
    @DisplayName("예외 메시지에 토큰 원문이 노출되지 않는다")
    void exceptionMessage_masksToken() {
        String rawToken = "header.payload.signature-that-should-not-leak";

        assertThat(new InvalidAccessTokenException(rawToken).getMessage())
                .doesNotContain(rawToken)
                .contains("header.p");
    }

    private MockHttpServletResponse commence(AuthenticationException exception) throws IOException, ServletException {
        MockHttpServletResponse response = new MockHttpServletResponse();
        entryPoint.commence(new MockHttpServletRequest(), response, exception);
        return response;
    }
}
