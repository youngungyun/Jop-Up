package com.ssafy.jobup.domain.wallet.repository;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.wallet.entity.Wallet;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class WalletRepositoryTest {

    private static final Long UNKNOWN_MEMBER_ID = 999_999L;

    @Autowired
    private TestEntityManager em;

    @Autowired
    private WalletRepository walletRepository;

    @Test
    @DisplayName("addBalance - 지갑 잔액을 증분만큼 올리고 갱신된 행 수 1을 반환한다")
    void addBalance_existingWallet_incrementsBalance() {
        Long memberId = persistWallet();

        int updatedRows = walletRepository.addBalance(memberId, 39_000L);
        em.clear();

        assertThat(updatedRows).isEqualTo(1);
        assertThat(walletRepository.findById(memberId).orElseThrow().getBalance())
                .isEqualTo(39_000L);
    }

    @Test
    @DisplayName("addBalance - 여러 번 호출하면 누적된다")
    void addBalance_calledTwice_accumulates() {
        Long memberId = persistWallet();

        walletRepository.addBalance(memberId, 39_000L);
        walletRepository.addBalance(memberId, 11_000L);
        em.clear();

        assertThat(walletRepository.findById(memberId).orElseThrow().getBalance())
                .isEqualTo(50_000L);
    }

    @Test
    @DisplayName("addBalance - 지갑이 없으면 아무 행도 갱신하지 않고 0을 반환한다")
    void addBalance_walletMissing_returnsZero() {
        int updatedRows = walletRepository.addBalance(UNKNOWN_MEMBER_ID, 39_000L);

        assertThat(updatedRows).isZero();
    }

    private Long persistWallet() {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        em.persist(member);

        Wallet wallet = Wallet.builder().member(member).build();
        em.persistAndFlush(wallet);
        em.clear();

        return member.getId();
    }
}
