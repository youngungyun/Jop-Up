package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.VerifyRequest;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;

/**
 * auth 서비스 테스트가 공유하는 픽스처.
 */
final class AuthFixtures {

    static final OAuthProvider PROVIDER = OAuthProvider.KAKAO;
    static final String PROVIDER_USER_ID = "provider_user_id";
    static final String TOKEN = "token";
    static final String EMAIL = "test@example.com";

    private AuthFixtures() {
    }

    static LoginRequest loginRequest(MemberRole role) {
        return new LoginRequest(role, PROVIDER, TOKEN);
    }

    static VerifyRequest verifyRequest(MemberRole role) {
        return new VerifyRequest(role, PROVIDER, TOKEN);
    }

    static Member member(Long memberId, MemberRole role) {
        Member member = Member.builder()
                .role(role)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }

    static OAuthAccount oAuthAccount(Member member) {
        return OAuthAccount.builder()
                .member(member)
                .provider(PROVIDER)
                .providerUserId(PROVIDER_USER_ID)
                .email(EMAIL)
                .build();
    }

    static MemberRefreshToken refreshToken(
            Member member, String tokenHash, Instant issuedAt, Instant expiresAt) {
        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash(tokenHash)
                .issuedAt(issuedAt)
                .expiresAt(expiresAt)
                .build();
    }
}
