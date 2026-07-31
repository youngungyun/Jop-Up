package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.jwt.exception.JwtParseException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.global.security.AccessTokenVerifier;
import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Map;

/**
 * 액세스 토큰 발급/검증. subject 는 memberId, role 클레임을 함께 싣는다.
 */
@Component
@RequiredArgsConstructor
public class AccessTokenProvider implements AccessTokenVerifier {

    private final JwtCodec codec;
    private final JwtProperties properties;

    public String create(Long memberId, MemberRole role) {
        return codec.sign(
                String.valueOf(memberId),
                properties.accessToken().expiration(),
                TokenType.ACCESS,
                Map.of(JwtClaims.ROLE, role.name())
        ).token();
    }

    @Override
    public AccessTokenClaims verify(String accessToken) throws
            ExpiredAccessTokenException,
            InvalidAccessTokenException {
        try {
            Claims claims = codec.parse(accessToken, TokenType.ACCESS);
            return new AccessTokenClaims(
                    Long.parseLong(claims.getSubject()),
                    claims.get(JwtClaims.ROLE, String.class)
            );
        } catch (ExpiredJwtException exception) {
            throw new ExpiredAccessTokenException(accessToken, exception);
        } catch (JwtParseException | NumberFormatException exception) {
            throw new InvalidAccessTokenException(accessToken, exception);
        }
    }
}
