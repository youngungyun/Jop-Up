package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.request.RefreshRequest;
import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.response.*;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.exception.DuplicatePhoneException;
import com.ssafy.jobup.domain.auth.jwt.*;
import com.ssafy.jobup.domain.auth.oauth.exception.InvalidTokenException;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderTokenExtractorManager;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserInfo;
import com.ssafy.jobup.domain.auth.repository.MemberRefreshTokenRepository;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Slf4j
public class AuthService {

    private final ProviderTokenExtractorManager extractorManager;
    private final OAuthAccountRepository oAuthAccountRepository;
    private final MemberRepository memberRepository;
    private final MemberRefreshTokenRepository refreshTokenRepository;
    private final JwtProvider jwtProvider;
    private final RefreshTokenHasher hasher;


    /**
     * OAuth 검증
     * 이미 존재하는 회원이면 로그인 처리. access token과 refresh token 발급
     * 없는 회원이면 signup token 발급하며 추가 정보 요청
     * @param request
     * @return
     */
    @Transactional
    public AuthResult loginIfExistingMember(LoginRequest request) {
        ProviderUserInfo providerUserInfo = extractorManager.extract(
                request.provider(),
                request.token()
        );
        String providerUserId = providerUserInfo.providerUserId();
        String email = providerUserInfo.email();

        return oAuthAccountRepository.findByProviderAndProviderUserId(request.provider(), providerUserId)
                .<AuthResult>map(oAuthAccount -> {
                    Member member = oAuthAccount.getMember();
                    Long memberId = member.getId();
                    MemberRole role = member.getRole();

                    var accessToken = jwtProvider.createAccessToken(memberId, role);
                    var refreshTokenInfo = jwtProvider.createRefreshToken(memberId);

                    log.info("Existing Member. Member ID: {}", memberId);
                    return new LoginResponse(
                            true,
                            new AuthTokens(
                                    accessToken,
                                    refreshTokenInfo.token()
                            )
                    );
                })
                .orElseGet(() -> {
                    log.info("Signup Required.");
                    return new SignupRequiredResponse(
                            false,
                            jwtProvider.createSignupToken(
                                    request.provider(), providerUserId, email));
                });
    }

    /**
     * 회원가입 처리 후 액세스 토큰과 리프레시 토큰 반환
     * @param request
     * @return
     */
    @Transactional
    public SignupResponse signup(SignupRequest request) throws
            DuplicatePhoneException {
        checkDuplicatePhone(request.phone());

        var member = createMember(request);
        var claims = jwtProvider.validateSignupToken(request.signupToken());
        var oAuthAccount = createOAuthAccount(member, claims);

        // cascade로 oAuthAccount까지 함께 저장
        var savedMember = memberRepository.save(member);

        var accessToken = jwtProvider.createAccessToken(savedMember.getId(), savedMember.getRole());
        var refreshTokenInfo = jwtProvider.createRefreshToken(savedMember.getId());

        var memberRefreshToken = createMemberRefreshToken(member, refreshTokenInfo);

        refreshTokenRepository.save(memberRefreshToken);

        return new SignupResponse(
                new AuthTokens(
                        accessToken,
                        refreshTokenInfo.token()
                )
        );
    }

    @Transactional(noRollbackFor = InvalidTokenException.class)
    public RefreshResponse refresh(RefreshRequest request) {
        String refreshToken = request.refreshToken();
        Long memberId = jwtProvider.validateRefreshToken(refreshToken);
        String hashedToken = hasher.hash(refreshToken);

        var memberRefreshToken = refreshTokenRepository.findByMemberIdAndTokenHash(memberId, hashedToken)
                .orElseThrow(() -> new InvalidTokenException(refreshToken));

        if (memberRefreshToken.isExpired()) {
            memberRefreshToken.revoke();
            throw new InvalidTokenException(refreshToken);
        } else if (memberRefreshToken.isRevoked()) {
            throw new InvalidTokenException(refreshToken);
        }

        MemberRole role = memberRefreshToken.getMember().getRole();
        return new RefreshResponse(jwtProvider.createAccessToken(memberId, role));
    }

    /**
     * 이미 가입된 전화번호인지 확인
     * @param phone
     * @throws DuplicatePhoneException 이미 존재하는 전화번호
     */
    private void checkDuplicatePhone(String phone) {
        boolean existsPhone = memberRepository.existsByPhone(phone);
        if (existsPhone) {
            log.warn("Signed reject. Duplicated Phone");
            throw new DuplicatePhoneException();
        }
    }

    private Member createMember(
            SignupRequest request
    ) {
        return Member.builder()
                .role(request.role())
                .phone(request.phone())
                .name(request.name())
                .status(MemberStatus.ACTIVE)
                .build();
    }

    private OAuthAccount createOAuthAccount(
            Member member,
            SignupTokenClaims claims
    ) {
        return OAuthAccount.builder()
                .member(member)
                .provider(claims.provider())
                .providerUserId(claims.providerUserId())
                .email(claims.email())
                .build();
    }

    private MemberRefreshToken createMemberRefreshToken(
            Member member,
            RefreshTokenInfo refreshTokenInfo) {
        var hashedToken = hasher.hash(refreshTokenInfo.token());

        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash(hashedToken)
                .issuedAt(refreshTokenInfo.issuedAt())
                .expiresAt(refreshTokenInfo.expiresAt())
                .build();
    }
}
