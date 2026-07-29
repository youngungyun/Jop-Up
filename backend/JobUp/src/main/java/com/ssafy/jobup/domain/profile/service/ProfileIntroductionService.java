package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.entity.ProfileIntroduction;
import com.ssafy.jobup.domain.profile.repository.ProfileIntroductionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProfileIntroductionService {

    private final MemberRepository memberRepository;
    private final ProfileIntroductionRepository introductionRepository;

    /**
     * 자기소개 변경 메서드
     * DB에 존재하면 엔티티 수정
     * DB에 없으면 엔티티 추가
     * @param memberId
     * @param introduction
     */
    @Transactional
    public void modify(Long memberId, String introduction) {
        introductionRepository.findByMemberId(memberId)
                .ifPresentOrElse(
                        (profileIntroduction) -> {
                            profileIntroduction.updateIntroduction(introduction);
                        },
                        () -> {
                            var member = memberRepository.getReferenceById(memberId);
                            var profileIntroduction = ProfileIntroduction.builder()
                                    .introduction(introduction)
                                    .member(member)
                                    .build();
                            introductionRepository.save(profileIntroduction);
                        }
                );
    }
}
