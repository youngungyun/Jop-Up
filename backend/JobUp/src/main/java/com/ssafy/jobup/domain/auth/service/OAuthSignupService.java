package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.SignupRequest;
import com.ssafy.jobup.domain.auth.dto.request.VerifyRequest;
import com.ssafy.jobup.domain.auth.dto.response.SignupResponse;
import com.ssafy.jobup.domain.auth.dto.response.VerifyResponse;
import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.exception.AlreadyExistsMemberException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenClaims;
import com.ssafy.jobup.domain.auth.jwt.SignupTokenProvider;
import com.ssafy.jobup.domain.auth.jwt.exception.InvalidSignupTokenException;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * OAuth 회원가입. 두 단계로 나뉜다.
 * <ol>
 *     <li>{@link #verify} — provider 토큰을 검증하고 가입 가능하면 signup token 을 발급</li>
 *     <li>{@link #signup} — signup token 과 추가 입력으로 회원을 생성</li>
 * </ol>
 * signup token 의 계약을 공유하는 한 흐름이므로 같은 서비스에 둔다.
 */
@Service
@RequiredArgsConstructor
public class OAuthSignupService {

    private final OAuthAccountResolver accountResolver;
    private final MemberRepository memberRepository;
    private final SignupTokenProvider signupTokenProvider;
    private final AuthTokenIssuer authTokenIssuer;
    private final WalletService walletService;
    private final TrustScoreService trustScoreService;

    /**
     * @throws AlreadyExistsMemberException 같은 역할로 이미 가입된 계정
     * @throws RoleMismatchException        같은 계정이 다른 역할로 가입되어 있는 경우
     */
    @Transactional(readOnly = true)
    public VerifyResponse verify(VerifyRequest request) throws
            AlreadyExistsMemberException, RoleMismatchException {
        ResolvedOAuthAccount resolved = accountResolver.resolve(request.provider(), request.token());

        if (resolved.isSignedUp()) {
            MemberRole signedUpRole = resolved.requireAccount().getMember().getRole();
            throw request.role() == signedUpRole
                    ? new AlreadyExistsMemberException()
                    : new RoleMismatchException();
        }

        return new VerifyResponse(signupTokenProvider.issue(
                request.provider(),
                resolved.userInfo().providerUserId(),
                resolved.userInfo().email(),
                request.role()
        ));
    }

    /**
     * @throws InvalidSignupTokenException signup token 이 유효하지 않거나 요청의 역할과 어긋나는 경우
     */
    @Transactional
    public SignupResponse signup(SignupRequest request) throws InvalidSignupTokenException {
        SignupTokenClaims claims = signupTokenProvider.verify(request.signupToken());
        if (claims.role() != request.role()) {
            throw new InvalidSignupTokenException(request.signupToken());
        }

        Member member = Member.builder()
                .role(request.role())
                .name(request.name())
                .status(MemberStatus.ACTIVE)
                .build();

        // 반환값을 쓰지 않지만 호출은 필수다. OAuthAccount 생성자가 member.assignOAuthAccount(this)를
        // 호출해 양방향 관계를 맺고, Member의 cascade가 이 계정을 함께 저장한다. 지우면 signup이 깨진다.
        OAuthAccount.builder()
                .member(member)
                .provider(claims.provider())
                .providerUserId(claims.providerUserId())
                .email(claims.email())
                .build();

        Member savedMember = memberRepository.save(member);

        if (savedMember.getRole() == MemberRole.WORKER) {
            walletService.createWallet(savedMember);
            trustScoreService.createScore(savedMember);
        }

        return new SignupResponse(authTokenIssuer.issueFor(savedMember));
    }
}
