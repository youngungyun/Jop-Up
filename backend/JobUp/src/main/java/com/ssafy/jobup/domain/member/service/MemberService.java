package com.ssafy.jobup.domain.member.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.dto.request.UpdateMemberInfoRequest;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import jakarta.transaction.Transactional;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class MemberService {

    private final MemberRepository memberRepository;

    @Transactional
    public void updateMemberInfo(Long memberId, UpdateMemberInfoRequest request) {
        Member member = memberRepository.findById(memberId)
                .orElseThrow(() -> new MemberNotFoundException());

        member.changeName(request.name());
    }
}
