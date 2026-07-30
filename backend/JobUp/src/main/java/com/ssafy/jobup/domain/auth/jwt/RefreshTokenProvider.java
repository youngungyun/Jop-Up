package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.jwt.exception.JwtParseException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import io.jsonwebtoken.ExpiredJwtException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Map;

/**
 * 리프레시 토큰 발급/검증. subject 는 memberId 이고 추가 클레임은 없다.
 */
@Component
@RequiredArgsConstructor
public class RefreshTokenProvider {

    private final JwtCodec codec;
    private final JwtProperties properties;

    public RefreshTokenInfo issue(Long memberId) {
        SignedToken signed = codec.sign(
                String.valueOf(memberId),
                properties.refreshToken().expiration(),
                TokenType.REFRESH,
                Map.of()
        );
        return new RefreshTokenInfo(signed.token(), signed.issuedAt(), signed.expiresAt());
    }

    /**
     * @return 토큰이 가리키는 memberId
     */
    public Long verify(String refreshToken) throws InvalidTokenException {
        try {
            return Long.valueOf(codec.parse(refreshToken, TokenType.REFRESH).getSubject());
        } catch (ExpiredJwtException | NumberFormatException | JwtParseException exception) {
            throw new InvalidTokenException(refreshToken, exception);
        }
    }
}
