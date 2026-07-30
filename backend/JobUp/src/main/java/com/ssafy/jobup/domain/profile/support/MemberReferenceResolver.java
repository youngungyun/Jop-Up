package com.ssafy.jobup.domain.profile.support;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * member의 reference 획득을 위한 클래스
 */
@Component
@RequiredArgsConstructor
public class MemberReferenceResolver {

    private final MemberRepository memberRepository;

    /**
     * FK 연결에 쓸 Member 참조를 리턴한다.
     *
     * @param memberId 회원 ID
     * @return 초기화되지 않은 Member 프록시
     */
    public Member resolve(Long memberId) {
        return memberRepository.getReferenceById(memberId);
    }
}
