package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.response.AuthResult;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.dto.response.SignupRequiredResponse;
import com.ssafy.jobup.domain.auth.jwt.JwtProvider;
import com.ssafy.jobup.domain.auth.oauth.extractor.ProviderUserIdExtractorManager;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AuthService {

    private final ProviderUserIdExtractorManager extractorManager;

    private final OAuthAccountRepository oAuthAccountRepository;

    private final JwtProvider jwtProvider;

    /**
     * OAuth 검증
     * 이미 존재하는 회원이면 로그인 처리. access token과 refresh token 발급
     * 없는 회원이면 signup token 발급하며 추가 정보 요청
     * @param request
     * @return
     */
    AuthResult loginIfExistingMember(LoginRequest request) {
        String providerUserId = extractorManager.extract(
                request.provider(),
                request.token()
        );

        return oAuthAccountRepository.findByProviderAndProviderUserId(request.provider(), providerUserId)
                .<AuthResult>map(oAuthAccount -> {
                    Long memberId = oAuthAccount.getMember().getId();
                    return new LoginResponse(
                            true,
                            jwtProvider.createAccessToken(memberId),
                            jwtProvider.createRefreshToken(memberId)
                    );
                })
                .orElseGet(() -> new SignupRequiredResponse(
                        jwtProvider.createSignupToken(request.provider(), providerUserId)));
    }
}
