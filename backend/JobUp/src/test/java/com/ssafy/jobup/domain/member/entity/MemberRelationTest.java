package com.ssafy.jobup.domain.member.entity;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.auth.repository.OAuthAccountRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class MemberRelationTest {

    @Autowired
    TestEntityManager em;

    @Autowired
    private OAuthAccountRepository oAuthAccountRepository;

    @Test
    @DisplayName("Member 저장시 cascade로 OAuthAccount가 함께 저장되는지 확인")
    void saveMember_cascade_OAuthAccount() {
        OAuthProvider provider = OAuthProvider.KAKAO;
        String providerUserId = "provider_user_id";
        String email = "test@example.com";

        var member = createMember("010-1234-5678");
        var oAuthAccount = createAccount(member, provider, providerUserId, email);

        // member와 함께 oAuthAccount가 DB에 저장됨
        var savedMember = em.persistAndFlush(member);
        em.clear();

        var found = oAuthAccountRepository.findByMemberId(savedMember.getId())
                .orElseThrow();

        assertThat(found.getId()).isGreaterThan(0L);
        assertThat(found.getProvider()).isEqualTo(provider);
        assertThat(found.getProviderUserId()).isEqualTo(providerUserId);
        assertThat(found.getEmail()).isEqualTo(email);
    }

    Member createMember(String phone) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .phone(phone)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        return member;
    }

    OAuthAccount createAccount(Member member, OAuthProvider provider,
                               String providerUserId, String email) {
        OAuthAccount account = OAuthAccount.builder()
                .member(member)
                .provider(provider)
                .providerUserId(providerUserId)
                .email(email)
                .build();

        return account;
    }
}