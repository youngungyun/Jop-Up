package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtBuilder;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;

@Component
public class JwtProvider {

    private static final String CLAIM_TYPE = "type";
    private static final String CLAIM_PROVIDER = "provider";
    private static final String SIGNUP_TOKEN_TYPE = "SIGNUP";

    private final SecretKey secretKey;
    private final long accessTokenExpirationMillis;
    private final long refreshTokenExpirationMillis;
    private final long signupTokenExpirationMillis;

    public JwtProvider(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.access-token.expiration}") long accessTokenExpirationMillis,
            @Value("${jwt.refresh-token.expiration}") long refreshTokenExpirationMillis,
            @Value("${jwt.signup-token.expiration}") long signupTokenExpirationMillis
    ) {
        this.secretKey = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.accessTokenExpirationMillis = accessTokenExpirationMillis;
        this.refreshTokenExpirationMillis = refreshTokenExpirationMillis;
        this.signupTokenExpirationMillis = signupTokenExpirationMillis;
    }

    public String createAccessToken(Long memberId) {
        return buildToken(String.valueOf(memberId), accessTokenExpirationMillis)
                .compact();
    }

    public String createRefreshToken(Long memberId) {
        return buildToken(String.valueOf(memberId), refreshTokenExpirationMillis)
                .compact();
    }

    public String createSignupToken(OAuthProvider provider, String providerUserId) {
        return buildToken(providerUserId, signupTokenExpirationMillis)
                .claim(CLAIM_PROVIDER, provider.name())
                .claim(CLAIM_TYPE, SIGNUP_TOKEN_TYPE)
                .compact();
    }

    /**
     * Signup Token 검증
     * 유효하지 않은 토큰이면 InvalidSignupTokenException 발생
     * @param token
     * @return
     */
    public SignupTokenClaims validateSignupToken(String token) {
        Claims claims = parseClaims(token);

        String type = claims.get(CLAIM_TYPE, String.class);
        String providerName = claims.get(CLAIM_PROVIDER, String.class);
        if (!SIGNUP_TOKEN_TYPE.equals(type) || providerName == null) {
            throw new InvalidSignupTokenException(token);
        }

        try {
            return new SignupTokenClaims(OAuthProvider.valueOf(providerName), claims.getSubject());
        } catch (IllegalArgumentException e) {
            throw new InvalidSignupTokenException(token);
        }
    }

    private Claims parseClaims(String token) {
        try {
            return Jwts.parser()
                    .verifyWith(secretKey)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
        } catch (JwtException | IllegalArgumentException e) {
            throw new InvalidSignupTokenException(token);
        }
    }

    private JwtBuilder buildToken(String subject, long expirationMillis) {
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(subject)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusMillis(expirationMillis)))
                .signWith(secretKey);
    }
}
