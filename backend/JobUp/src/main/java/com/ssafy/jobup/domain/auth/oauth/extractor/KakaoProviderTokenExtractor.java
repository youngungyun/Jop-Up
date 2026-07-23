package com.ssafy.jobup.domain.auth.oauth.extractor;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidIdTokenException;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.stereotype.Component;

/**
 * Kakao 담당
 * id token에서 provider_user_id와 email 추출.
 */
@Component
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
    public ProviderUserInfo extract(@NonNull String token) throws InvalidIdTokenException {
        Jwt jwt = jwtDecoder.decode(token);
        validateAudience(jwt);
        return new ProviderUserInfo(jwt.getSubject(), jwt.getClaimAsString("email"));
    }

    private void validateAudience(Jwt jwt) {
        if (!jwt.getAudience().contains(clientId)) {
            throw new InvalidIdTokenException(jwt.toString());
        }
    }
}
