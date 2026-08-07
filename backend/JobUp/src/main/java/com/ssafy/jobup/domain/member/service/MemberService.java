package com.ssafy.jobup.domain.member.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.dto.request.UpdateMemberInfoRequest;
import com.ssafy.jobup.domain.member.dto.response.MemberResponse;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MemberService {

    private final MemberRepository memberRepository;

    @Transactional(readOnly = true)
    public MemberResponse getMyInfo(Long memberId) {
        var member = memberRepository.findById(memberId)
                .orElseThrow(MemberNotFoundException::new);

        return MemberResponse.fromEntity(member);
    }

    @Transactional
    public void updateMemberInfo(Long memberId, UpdateMemberInfoRequest request) {
        Member member = memberRepository.findById(memberId)
                .orElseThrow(MemberNotFoundException::new);

        member.changeName(request.name());
    }
}
