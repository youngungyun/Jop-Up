package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class MemberRefreshTokenRepositoryTest {

    @Autowired
    TestEntityManager em;

    @Autowired
    private MemberRefreshTokenRepository refreshTokenRepository;

    @Test
    @DisplayName("memberId와 tokenHash가 모두 일치하는 refresh token을 찾는다")
    void findByMemberIdAndTokenHash_matches_returnsToken() {
        Member member = createMember("010-1234-5678");
        em.persist(member);
        MemberRefreshToken refreshToken = createRefreshToken(member, "hashed-token");
        em.persistAndFlush(refreshToken);
        em.clear();

        var found = refreshTokenRepository.findByMemberIdAndTokenHash(member.getId(), "hashed-token");

        assertThat(found).isPresent();
        assertThat(found.get().getMember().getId()).isEqualTo(member.getId());
        assertThat(found.get().getTokenHash()).isEqualTo("hashed-token");
    }

    @Test
    @DisplayName("tokenHash가 다르면 조회되지 않는다")
    void findByMemberIdAndTokenHash_differentHash_returnsEmpty() {
        Member member = createMember("010-1234-5678");
        em.persist(member);
        MemberRefreshToken refreshToken = createRefreshToken(member, "hashed-token");
        em.persistAndFlush(refreshToken);
        em.clear();

        var found = refreshTokenRepository.findByMemberIdAndTokenHash(member.getId(), "other-hash");

        assertThat(found).isEmpty();
    }

    @Test
    @DisplayName("memberId가 다르면 조회되지 않는다")
    void findByMemberIdAndTokenHash_differentMemberId_returnsEmpty() {
        Member member = createMember("010-1234-5678");
        em.persist(member);
        MemberRefreshToken refreshToken = createRefreshToken(member, "hashed-token");
        em.persistAndFlush(refreshToken);
        em.clear();

        var found = refreshTokenRepository.findByMemberIdAndTokenHash(member.getId() + 1, "hashed-token");

        assertThat(found).isEmpty();
    }

    private Member createMember(String phone) {
        return Member.builder()
                .role(MemberRole.WORKER)
                .phone(phone)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
    }

    private MemberRefreshToken createRefreshToken(Member member, String tokenHash) {
        Instant now = Instant.now();
        return MemberRefreshToken.builder()
                .member(member)
                .tokenHash(tokenHash)
                .issuedAt(now)
                .expiresAt(now.plusSeconds(3600))
                .build();
    }
}
