package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.jwt.exception.JwtParseException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtBuilder;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;
import java.util.Map;

/**
 * jjwt 와 서명 키를 아는 유일한 클래스.
 * <p>
 * 토큰 종류별 클레임 규칙은 각 {@code *TokenProvider} 가 알고, 여기서는 서명과 파싱만 다룬다.
 * 시간은 {@link Clock} 으로 주입받으므로 테스트에서 만료를 흉내내기 위해
 * 음수 만료시간 같은 트릭이 필요하지 않다.
 */
@Component
public class JwtCodec {

    private final SecretKey secretKey;
    private final Clock clock;

    public JwtCodec(JwtProperties properties, Clock clock) {
        this.secretKey = Keys.hmacShaKeyFor(properties.secret().getBytes(StandardCharsets.UTF_8));
        this.clock = clock;
    }

    public SignedToken sign(String subject, Duration ttl, TokenType type, Map<String, Object> claims) {
        Instant issuedAt = clock.instant();
        return sign(subject, issuedAt, issuedAt.plus(ttl), type, claims);
    }

    public SignedToken sign(String subject, Instant issuedAt, Instant expiresAt,
                            TokenType type, Map<String, Object> claims) {
        JwtBuilder builder = Jwts.builder()
                .subject(subject)
                .issuedAt(Date.from(issuedAt))
                .expiration(Date.from(expiresAt));

        claims.forEach(builder::claim);

        // 용도는 호출자가 넘긴 클레임으로 덮어쓸 수 없도록 마지막에 싣는다.
        builder.claim(JwtClaims.TYPE, type.name()).signWith(secretKey);

        return new SignedToken(builder.compact(), issuedAt, expiresAt);
    }

    /**
     * 서명과 용도를 검증하고 payload 를 반환한다.
     * <p>
     * 용도가 어긋난 토큰은 서명이 유효해도 거부한다. 이것이 signup 토큰을 액세스 토큰으로
     * 재사용하는 경로를 막는 지점이다.
     *
     * @param expected 이 토큰이 반드시 가지고 있어야 하는 용도
     * @throws ExpiredJwtException 만료된 토큰 (호출자가 만료를 따로 구분할 수 있도록 그대로 던진다)
     * @throws JwtParseException   서명 불일치, 형식 오류, 용도 불일치
     */
    public Claims parse(String token, TokenType expected) throws JwtParseException, ExpiredJwtException {
        Claims claims;
        try {
            claims = Jwts.parser()
                    .verifyWith(secretKey)
                    .clock(() -> Date.from(clock.instant()))
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
        } catch (ExpiredJwtException exception) {
            throw exception;
        } catch (JwtException | IllegalArgumentException exception) {
            throw new JwtParseException(token, exception);
        }

        if (!expected.name().equals(claims.get(JwtClaims.TYPE, String.class))) {
            throw new JwtParseException(token);
        }
        return claims;
    }
}
