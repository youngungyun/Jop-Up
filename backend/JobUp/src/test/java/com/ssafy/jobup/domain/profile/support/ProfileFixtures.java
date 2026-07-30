package com.ssafy.jobup.domain.profile.support;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.springframework.test.util.ReflectionTestUtils;

/**
 * 프로필 하위 기능 테스트가 공유하는 픽스처.
 *
 * <p>기능 슬라이스 5개가 전부 같은 Member 픽스처를 필요로 해서 각 테스트에 복사돼 있었다.
 * auth 의 {@code AuthFixtures} 와 같은 형태를 따르되, 여기서는 여러 서브패키지에서
 * 쓰이므로 public 이다.
 */
public final class ProfileFixtures {

    private ProfileFixtures() {
    }

    /**
     * ID 가 채워진 Member 를 만든다.
     * ID 는 DB 가 생성하는 값이라 빌더로는 넣을 수 없어 리플렉션으로 주입한다.
     */
    public static Member member(Long memberId) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }
}
