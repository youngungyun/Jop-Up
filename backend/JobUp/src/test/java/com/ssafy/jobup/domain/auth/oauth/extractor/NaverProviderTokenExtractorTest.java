package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.oauth.exception.InternalProviderException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class NaverProviderTokenExtractorTest {

    private static final String USER_INFO_URI = "https://openapi.naver.com/v1/nid/me";
    private static final String ACCESS_TOKEN = "access_token";

    private final RestClient.Builder restClientBuilder = RestClient.builder().baseUrl(USER_INFO_URI);
    private final MockRestServiceServer mockServer = MockRestServiceServer.bindTo(restClientBuilder).build();
    private final NaverProviderTokenExtractor extractor =
            new NaverProviderTokenExtractor(restClientBuilder.build());

    @Test
    @DisplayName("access token으로 Naver 프로필을 조회해 provider_user_id와 email을 추출한다")
    void extract_providerUserId() {
        String providerUserId = "provider_user_id";
        String email = "test@example.com";

        mockServer.expect(requestTo(USER_INFO_URI))
                .andExpect(header("Authorization", "Bearer " + ACCESS_TOKEN))
                .andRespond(withSuccess("""
                        {
                          "resultcode": "00",
                          "message": "success",
                          "response": {
                            "id": "%s",
                            "email": "%s"
                          }
                        }
                        """.formatted(providerUserId, email), MediaType.APPLICATION_JSON));

        ProviderUserInfo extractResult = extractor.extract(ACCESS_TOKEN);

        assertThat(extractResult.providerUserId()).isEqualTo(providerUserId);
        assertThat(extractResult.email()).isEqualTo(email);
    }

    @Test
    @DisplayName("응답 바디가 비어 profile이 null이면 예외가 발생한다")
    void extract_nullProfile_throwsException() {
        mockServer.expect(requestTo(USER_INFO_URI))
                .andRespond(withSuccess());

        assertThatThrownBy(() -> extractor.extract(ACCESS_TOKEN))
                .isInstanceOf(InternalProviderException.class);
    }

    @Test
    @DisplayName("profile.response가 null이면 예외가 발생한다")
    void extract_nullResponse_throwsException() {
        mockServer.expect(requestTo(USER_INFO_URI))
                .andRespond(withSuccess("""
                        {
                          "resultcode": "00",
                          "message": "success",
                          "response": null
                        }
                        """, MediaType.APPLICATION_JSON));

        assertThatThrownBy(() -> extractor.extract(ACCESS_TOKEN))
                .isInstanceOf(InternalProviderException.class);
    }

    @Test
    @DisplayName("profile.response.id가 null이면 예외가 발생한다")
    void extract_nullProviderUserId_throwsException() {
        mockServer.expect(requestTo(USER_INFO_URI))
                .andRespond(withSuccess("""
                        {
                          "resultcode": "00",
                          "message": "success",
                          "response": {
                            "id": null
                          }
                        }
                        """, MediaType.APPLICATION_JSON));

        assertThatThrownBy(() -> extractor.extract(ACCESS_TOKEN))
                .isInstanceOf(InternalProviderException.class);
    }

    @Test
    @DisplayName("resultCode가 성공(00)이 아니면 토큰이 유효하지 않다는 예외가 발생한다")
    void extract_failureResultCode_throwsException() {
        mockServer.expect(requestTo(USER_INFO_URI))
                .andRespond(withSuccess("""
                        {
                          "resultcode": "024",
                          "message": "Authentication failed",
                          "response": null
                        }
                        """, MediaType.APPLICATION_JSON));

        assertThatThrownBy(() -> extractor.extract(ACCESS_TOKEN))
                .isInstanceOf(InvalidTokenException.class);
    }
}
