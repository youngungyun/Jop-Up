package com.ssafy.jobup.domain.member.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.dto.request.UpdateMemberInfoRequest;
import com.ssafy.jobup.domain.member.dto.response.MemberResponse;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.InjectMocks;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class MemberServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private MemberRepository memberRepository;

    @InjectMocks
    private MemberService memberService;

    @Test
    @DisplayName("getMyInfo - 존재하는 회원이면 회원 정보를 반환한다")
    void getMyInfo_existingMember_returnsMemberResponse() {
        Member member = createMember(MEMBER_ID, "홍길동");
        given(memberRepository.findById(MEMBER_ID)).willReturn(Optional.of(member));

        MemberResponse response = memberService.getMyInfo(MEMBER_ID);

        assertThat(response.name()).isEqualTo("홍길동");
    }

    @Test
    @DisplayName("getMyInfo - 존재하지 않는 회원이면 MemberNotFoundException 을 던진다")
    void getMyInfo_noSuchMember_throwsMemberNotFoundException() {
        given(memberRepository.findById(MEMBER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> memberService.getMyInfo(MEMBER_ID))
                .isInstanceOf(MemberNotFoundException.class);
    }

    @Test
    @DisplayName("updateMemberInfo - 존재하는 회원이면 이름을 변경한다")
    void updateMemberInfo_existingMember_changesName() {
        Member member = createMember(MEMBER_ID, "홍길동");
        given(memberRepository.findById(MEMBER_ID)).willReturn(Optional.of(member));

        memberService.updateMemberInfo(MEMBER_ID, new UpdateMemberInfoRequest("김철수"));

        assertThat(member.getName()).isEqualTo("김철수");
    }

    @Test
    @DisplayName("updateMemberInfo - 존재하지 않는 회원이면 MemberNotFoundException 을 던진다")
    void updateMemberInfo_noSuchMember_throwsMemberNotFoundException() {
        given(memberRepository.findById(MEMBER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() ->
                memberService.updateMemberInfo(MEMBER_ID, new UpdateMemberInfoRequest("김철수")))
                .isInstanceOf(MemberNotFoundException.class);
    }

    private Member createMember(Long memberId, String name) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name(name)
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }
}
