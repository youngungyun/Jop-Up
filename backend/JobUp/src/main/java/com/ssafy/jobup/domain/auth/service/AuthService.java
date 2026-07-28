package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.*;
import com.ssafy.jobup.domain.auth.dto.response.*;
import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.exception.DuplicatePhoneException;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.jwt.*;
import com.ssafy.jobup.domain.auth.exception.AlreadyExistsMemberException;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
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

import java.util.Optional;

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
     * 로그인 시도
     * @param request
     * @throws MemberNotFoundException 존재하지 않는 회원
     * @return 액세스 토큰 및 리프레시 토큰
     */
    @Transactional
    public LoginResponse login(LoginRequest request) throws
            MemberNotFoundException, RoleMismatchException {
        ProviderUserInfo providerUserInfo = extractorManager.extract(
                request.provider(),
                request.token()
        );
        var providerUserId = providerUserInfo.providerUserId();

        var foundOAuthAccount = oAuthAccountRepository.findByProviderAndProviderUserId(
                request.provider(), providerUserId)
                .orElseThrow(() -> new MemberNotFoundException());

        if (request.role() != foundOAuthAccount.getMember().getRole()) {
            throw new RoleMismatchException();
        }

        var memberId = foundOAuthAccount.getMember().getId();
        var role = foundOAuthAccount.getMember().getRole();

        var accessToken = jwtProvider.createAccessToken(memberId, role);
        var refreshTokenInfo = jwtProvider.createRefreshToken(memberId);

        var memberRefreshToken = createMemberRefreshToken(foundOAuthAccount.getMember(), refreshTokenInfo);
        refreshTokenRepository.save(memberRefreshToken);

        return new LoginResponse(
                new AuthTokens(accessToken, refreshTokenInfo.token()
                ));
    }

    @Transactional(readOnly = true)
    public VerifyResponse verify(VerifyRequest request) throws
            AlreadyExistsMemberException, RoleMismatchException {
        ProviderUserInfo providerUserInfo = extractorManager.extract(
                request.provider(),
                request.token()
        );
        var providerUserId = providerUserInfo.providerUserId();

        Optional<OAuthAccount> oAuthAccount = oAuthAccountRepository.findByProviderAndProviderUserId(
                request.provider(), providerUserId);

        // 이미 가입된 계정
        if (oAuthAccount.isPresent()) {
            if (request.role() == oAuthAccount.get().getMember().getRole()) {
                throw new AlreadyExistsMemberException();
            }
            throw new RoleMismatchException();
        }

        // SignUp Token 발급
        var signupToken = jwtProvider.createSignupToken(
                request.provider(),
                providerUserId,
                providerUserInfo.email(),
                request.role()
        );
        return new VerifyResponse(signupToken);
    }

    /**
     * 회원가입 처리 후 액세스 토큰과 리프레시 토큰 반환
     * @param request
     * @return
     */
    @Transactional
    public SignupResponse signup(SignupRequest request) throws
            DuplicatePhoneException, InvalidSignupTokenException {
        checkDuplicatePhone(request.phone());

        var member = createMember(request);
        var claims = jwtProvider.validateSignupToken(request.signupToken());
        validateClaims(claims, request.role(), request.signupToken());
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

    @Transactional
    public void logout(LogoutRequest request) {
        String hashedToken = hasher.hash(request.refreshToken());
        var memberRefreshToken = refreshTokenRepository.findByTokenHash(hashedToken)
                .orElseThrow(() -> new InvalidTokenException(request.refreshToken()));
        memberRefreshToken.revoke();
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

    /**
     * Signup Token의 Claims 검증
     * @param claims
     */
    private void validateClaims(SignupTokenClaims claims, MemberRole role, String signupToken) {
        if (claims.role() != role) {
            throw new InvalidSignupTokenException(signupToken);
        }
    }
}
