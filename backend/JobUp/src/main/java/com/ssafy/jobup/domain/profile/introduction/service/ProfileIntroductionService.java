package com.ssafy.jobup.domain.profile.introduction.service;

import com.ssafy.jobup.domain.profile.introduction.dto.response.IntroductionResponse;
import com.ssafy.jobup.domain.profile.introduction.entity.ProfileIntroduction;
import com.ssafy.jobup.domain.profile.introduction.repository.ProfileIntroductionRepository;
import com.ssafy.jobup.domain.profile.support.MemberReferenceResolver;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProfileIntroductionService {

    private static final String EMPTY_INTRODUCTION = "";

    private final MemberReferenceResolver memberReferenceResolver;
    private final ProfileIntroductionRepository introductionRepository;

    /**
     * 자기소개 조회 메서드
     * 최초 입력 전에는 DB에 엔티티가 없으므로 빈 문자열을 리턴한다.
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public IntroductionResponse getIntroduction(Long memberId) {
        String introduction = introductionRepository.findByMemberId(memberId)
                .map(ProfileIntroduction::getIntroduction)
                .orElse(EMPTY_INTRODUCTION);

        return new IntroductionResponse(introduction);
    }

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
                            var member = memberReferenceResolver.resolve(memberId);
                            var profileIntroduction = ProfileIntroduction.builder()
                                    .introduction(introduction)
                                    .member(member)
                                    .build();
                            introductionRepository.save(profileIntroduction);
                        }
                );
    }
}
