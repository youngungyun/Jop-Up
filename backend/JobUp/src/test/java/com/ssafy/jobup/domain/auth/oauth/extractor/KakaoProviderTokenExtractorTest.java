package com.ssafy.jobup.domain.auth.oauth.extractor;

import java.util.Date;
import javax.crypto.SecretKey;

import com.ssafy.jobup.domain.auth.oauth.exception.InvalidIdTokenException;
import lombok.extern.slf4j.Slf4j;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;

import io.jsonwebtoken.Jwts;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@Slf4j
class KakaoProviderTokenExtractorTest {

    private static final String CLIENT_ID = "kakao-rest-api-key";

    // 실제 운영에서는 Kakao JWKS로 서명을 검증하지만,
    // 테스트에서는 같은 대칭키로 서명/검증해 외부 의존 없이 디코딩 로직만 검증한다.
    private static final SecretKey SECRET_KEY = Jwts.SIG.HS256.key().build();
    private static final JwtDecoder TEST_JWT_DECODER = NimbusJwtDecoder.withSecretKey(SECRET_KEY)
            .macAlgorithm(MacAlgorithm.HS256)
            .build();

    KakaoProviderTokenExtractor extractor = new KakaoProviderTokenExtractor(TEST_JWT_DECODER, CLIENT_ID);

    @Test
    @DisplayName("id token을 파싱하여 provider_user_id와 email을 추출")
    void extract_providerUserId() {
        String providerUserId = "provider_user_id";
        String email = "test@example.com";
        String idToken = createIdToken(providerUserId, CLIENT_ID, email);

        ProviderUserInfo extractResult = extractor.extract(idToken);

        assertThat(extractResult.providerUserId()).isEqualTo(providerUserId);
        assertThat(extractResult.email()).isEqualTo(email);
    }

    @Test
    @DisplayName("audience(aud)가 우리 앱의 client id와 다르면 예외가 발생한다")
    void extract_invalidAudience_throwsException() {
        String idToken = createIdToken("provider_user_id", "other-client-id", "test@example.com");


        assertThatThrownBy(() -> extractor.extract(idToken))
                .isInstanceOf(InvalidIdTokenException.class);
    }

    /**
     * 테스트용 id token(JWT)을 생성한다. sub 클레임에 provider_user_id를,
     * aud 클레임에 audience를, email 클레임에 email을 담아 Kakao id_token(OIDC)과 동일한 형태로 구성한다.
     */
    private String createIdToken(String providerUserId, String audience, String email) {
        var token = Jwts.builder()
                .subject(providerUserId)
                .audience().add(audience).and()
                .claim("email", email)
                .issuedAt(new Date())
                .expiration(new Date(System.currentTimeMillis() + 3600_000))
                .signWith(SECRET_KEY)
                .compact();
        log.info("id token: {}", token);
        return token;
    }
}