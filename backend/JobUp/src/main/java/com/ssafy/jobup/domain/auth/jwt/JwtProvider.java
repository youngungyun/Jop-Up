package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.auth.jwt.exception.JwtParseException;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.global.security.exception.ExpiredAccessTokenException;
import com.ssafy.jobup.global.security.exception.InvalidAccessTokenException;
import io.jsonwebtoken.*;
import io.jsonwebtoken.security.Keys;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;

@Component
@Slf4j
public class JwtProvider {

    private static final String CLAIM_TYPE = "type";
    private static final String CLAIM_PROVIDER = "provider";
    private static final String CLAIM_EMAIL = "email";
    private static final String CLAIM_ROLE = "role";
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

    public String createAccessToken(Long memberId, MemberRole role) {
        return buildToken(String.valueOf(memberId), accessTokenExpirationMillis)
                .claim(CLAIM_ROLE, role.name())
                .compact();
    }

    /**
     * Refresh token 발급.
     * 서비스 계층에서 토큰을 재파싱하지 않고 발급/만료 시간을 알 수 있도록
     * 토큰 문자열과 함께 issuedAt, expiresAt을 담은 {@link RefreshTokenInfo}를 반환한다.
     * @param memberId
     * @return 발급된 refresh token 정보
     */
    public RefreshTokenInfo createRefreshToken(Long memberId) {
        Instant issuedAt = Instant.now();
        Instant expiresAt = issuedAt.plusMillis(refreshTokenExpirationMillis);

        String token = buildToken(String.valueOf(memberId), issuedAt, expiresAt)
                .compact();

        return new RefreshTokenInfo(token, issuedAt, expiresAt);
    }

    public String createSignupToken(OAuthProvider provider, String providerUserId, String email, MemberRole role) {
        return buildToken(providerUserId, signupTokenExpirationMillis)
                .claim(CLAIM_PROVIDER, provider.name())
                .claim(CLAIM_TYPE, SIGNUP_TOKEN_TYPE)
                .claim(CLAIM_EMAIL, email)
                .claim(CLAIM_ROLE, role.toString())
                .compact();
    }

    /**
     * Signup Token 검증
     * type, provider, email 클레임이 모두 유효해야 하며,
     * 유효하지 않은 토큰이면 InvalidSignupTokenException 발생
     * @param token
     * @return
     */
    public SignupTokenClaims validateSignupToken(String token) throws InvalidSignupTokenException {
        Claims claims;
        try {
            claims = parseToken(token);
        } catch (JwtParseException | ExpiredJwtException exception) {
            throw new InvalidSignupTokenException(token);
        }
        String type = claims.get(CLAIM_TYPE, String.class);
        String providerName = claims.get(CLAIM_PROVIDER, String.class);
        String email = claims.get(CLAIM_EMAIL, String.class);
        String roleName = claims.get(CLAIM_ROLE, String.class);
        if (!SIGNUP_TOKEN_TYPE.equals(type) || providerName == null || email == null || roleName == null) {
            throw new InvalidSignupTokenException(token);
        }

        try {
            MemberRole role = MemberRole.valueOf(roleName);
            return new SignupTokenClaims(OAuthProvider.valueOf(providerName), claims.getSubject(), email, role);
        } catch (IllegalArgumentException e) {
            log.warn("Signup token parsing failed: {}", e.getMessage());
            throw new InvalidSignupTokenException(token, e);
        }
    }

    /**
     * 액세스 토큰 검증
     * @return 검증 후 토큰에서 추출한 memberId와 role
     */
    public AccessTokenClaims validateAccessToken(String accessToken) throws
            ExpiredAccessTokenException,
            InvalidAccessTokenException {
        try {
            Claims claims = parseToken(accessToken);
            return new AccessTokenClaims(
                    Long.parseLong(claims.getSubject()),
                    claims.get("role", String.class)
            );
        } catch (ExpiredJwtException exception) {
            throw new ExpiredAccessTokenException(accessToken, exception);
        } catch (JwtParseException | NumberFormatException exception) {
            throw new InvalidAccessTokenException(accessToken, exception);
        }
    }

    public Long validateRefreshToken(String refreshToken) throws InvalidTokenException {
        try {
            var claims = parseToken(refreshToken);
            return Long.valueOf(claims.getSubject());
        } catch (ExpiredJwtException | NumberFormatException | JwtParseException exception) {
            throw new InvalidTokenException(refreshToken, exception);
        }
    }

    /**
     * 토큰 파싱하여 Claims 리턴
     * @param token 토큰
     * @return
     * @throws JwtParseException
     * @throws ExpiredJwtException
     */
    private Claims parseToken(String token) throws JwtParseException, ExpiredJwtException {
        try {
            return Jwts.parser()
                    .verifyWith(secretKey)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
        } catch (ExpiredJwtException exception) {
            throw exception;
        } catch (JwtException | IllegalArgumentException exception) {
            throw new JwtParseException(token, exception);
        }
    }

    private JwtBuilder buildToken(String subject, long expirationMillis) {
        Instant now = Instant.now();
        return buildToken(subject, now, now.plusMillis(expirationMillis));
    }

    private JwtBuilder buildToken(String subject, Instant issuedAt, Instant expiresAt) {
        return Jwts.builder()
                .subject(subject)
                .issuedAt(Date.from(issuedAt))
                .expiration(Date.from(expiresAt))
                .signWith(secretKey);
    }

    public record AccessTokenClaims(
            Long memberId,
            String role
    ) {
    }
}
