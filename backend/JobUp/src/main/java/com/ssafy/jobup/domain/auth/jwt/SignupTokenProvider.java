package com.ssafy.jobup.domain.auth.jwt;

import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.auth.jwt.exception.JwtParseException;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.Map;

/**
 * 회원가입 절차용 단기 토큰 발급/검증.
 * <p>
 * verify 단계에서 확인한 provider 사용자 정보를 signup 단계까지 서버가 상태 없이 전달하는 수단이다.
 * subject 는 providerUserId 다.
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class SignupTokenProvider {

    private final JwtCodec codec;
    private final JwtProperties properties;

    public String issue(OAuthProvider provider, String providerUserId, String email, MemberRole role) {
        return codec.sign(
                providerUserId,
                properties.signupToken().expiration(),
                TokenType.SIGNUP,
                Map.of(
                        JwtClaims.PROVIDER, provider.name(),
                        JwtClaims.EMAIL, email,
                        JwtClaims.ROLE, role.name()
                )
        ).token();
    }

    /**
     * provider, email, role 클레임이 모두 있어야 한다.
     * 용도(SIGNUP) 검증은 {@link JwtCodec#parse} 가 담당한다.
     */
    public SignupTokenClaims verify(String signupToken) throws InvalidSignupTokenException {
        Claims claims = parse(signupToken);

        String providerName = claims.get(JwtClaims.PROVIDER, String.class);
        String email = claims.get(JwtClaims.EMAIL, String.class);
        String roleName = claims.get(JwtClaims.ROLE, String.class);

        if (providerName == null || email == null || roleName == null) {
            throw new InvalidSignupTokenException(signupToken);
        }

        try {
            return new SignupTokenClaims(
                    OAuthProvider.valueOf(providerName),
                    claims.getSubject(),
                    email,
                    MemberRole.valueOf(roleName)
            );
        } catch (IllegalArgumentException exception) {
            log.warn("Signup token parsing failed: {}", exception.getMessage());
            throw new InvalidSignupTokenException(signupToken, exception);
        }
    }

    private Claims parse(String signupToken) {
        try {
            return codec.parse(signupToken, TokenType.SIGNUP);
        } catch (JwtParseException | ExpiredJwtException exception) {
            throw new InvalidSignupTokenException(signupToken);
        }
    }
}
