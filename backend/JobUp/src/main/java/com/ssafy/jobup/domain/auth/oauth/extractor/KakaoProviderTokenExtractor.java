package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * Kakao 담당
 * id token에서 provider_user_id와 email 추출.
 */
@Component
@Slf4j
public class KakaoProviderTokenExtractor implements ProviderTokenExtractor {

    private final JwtDecoder jwtDecoder;
    private final String clientId;

    public KakaoProviderTokenExtractor(JwtDecoder jwtDecoder, @Value("${kakao.client-id}") String clientId) {
        this.jwtDecoder = jwtDecoder;
        this.clientId = clientId;
    }

    @Override
    public OAuthProvider getProvider() {
        return OAuthProvider.KAKAO;
    }

    @Override
    public ProviderUserInfo extract(@NonNull String token) throws InvalidTokenException {
        Jwt jwt;
        try {
            jwt = jwtDecoder.decode(token);
        } catch (JwtException exception) {
            log.warn("Kakao ID Token decode failed: {}", exception.getMessage());
            throw new InvalidTokenException(token);
        }
        validateAudience(jwt);
        return new ProviderUserInfo(jwt.getSubject(), jwt.getClaimAsString("email"));
    }

    private void validateAudience(Jwt jwt) {
        List<String> audience = jwt.getAudience();
        if (audience == null || !audience.contains(clientId)) {
            log.warn("Kakao ID token audience mismatch. expected={}, actual={}", clientId, audience);
            throw new InvalidTokenException(jwt.getTokenValue());
        }
    }
}
