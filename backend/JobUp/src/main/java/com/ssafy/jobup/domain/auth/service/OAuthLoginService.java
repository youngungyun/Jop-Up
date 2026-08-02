package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.entity.Member;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 이미 가입된 회원의 OAuth 로그인.
 */
@Service
@RequiredArgsConstructor
public class OAuthLoginService {

    private final OAuthAccountResolver accountResolver;
    private final AuthTokenIssuer authTokenIssuer;

    /**
     * @throws MemberNotFoundException 가입되지 않은 계정
     */
    @Transactional
    public LoginResponse login(LoginRequest request) throws MemberNotFoundException {
        Member member = accountResolver.resolve(request.provider(), request.token())
                .requireAccount()
                .getMember();

        return new LoginResponse(
                member.getRole(),
                authTokenIssuer.issueFor(member));
    }
}
