package com.ssafy.jobup.global;

import com.ssafy.jobup.domain.auth.dto.response.LoginResponse;
import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.auth.service.AuthTokenIssuer;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class DevLoginService {

    private final MemberRepository memberRepository;
    private final AuthTokenIssuer authTokenIssuer;
    @Value("${dev.login.worker-id}")
    private Long workerId;

    @Value("${dev.login.employer-id}")
    private Long employerId;

    public LoginResponse devLogin(MemberRole role) {
        Long memberId = (role == MemberRole.WORKER) ? workerId : employerId;

        var member = memberRepository.findById(memberId)
                .orElseThrow(MemberNotFoundException::new);

        return new LoginResponse(member.getRole(), authTokenIssuer.issueFor(member));
    }
}
