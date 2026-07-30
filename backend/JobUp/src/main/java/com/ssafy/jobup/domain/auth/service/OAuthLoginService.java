package com.ssafy.jobup.domain.auth.service;

import com.ssafy.jobup.domain.auth.dto.request.LoginRequest;
import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.exception.RoleMismatchException;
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
     * @throws RoleMismatchException   같은 계정이 다른 역할로 가입되어 있는 경우
     */
    @Transactional
    public LoginResponse login(LoginRequest request) throws
            MemberNotFoundException, RoleMismatchException {
        Member member = accountResolver.resolve(request.provider(), request.token())
                .requireAccount()
                .getMember();

        if (request.role() != member.getRole()) {
            throw new RoleMismatchException();
        }

        return new LoginResponse(authTokenIssuer.issueFor(member));
    }
}
