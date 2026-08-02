package com.ssafy.jobup.domain.wallet.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.wallet.dto.response.WalletResponse;
import com.ssafy.jobup.domain.wallet.entity.Wallet;
import com.ssafy.jobup.domain.wallet.exception.WalletNotFoundException;
import com.ssafy.jobup.domain.wallet.repository.WalletRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class WalletServiceTest {

    private static final Long MEMBER_ID = 100L;

    @Mock
    private WalletRepository walletRepository;

    @InjectMocks
    private WalletService walletService;

    // ----- getMyBalance() -----

    @Test
    @DisplayName("getMyBalance - 지갑의 현재 잔액을 반환한다")
    void getMyBalance_walletExists_returnsBalance() {
        Wallet wallet = wallet(39_000L);
        given(walletRepository.findById(MEMBER_ID)).willReturn(Optional.of(wallet));

        WalletResponse response = walletService.getMyBalance(MEMBER_ID);

        assertThat(response.balance()).isEqualTo(39_000L);
    }

    @Test
    @DisplayName("getMyBalance - 지갑이 없으면 WalletNotFoundException 발생")
    void getMyBalance_walletMissing_throwsWalletNotFoundException() {
        given(walletRepository.findById(MEMBER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> walletService.getMyBalance(MEMBER_ID))
                .isInstanceOf(WalletNotFoundException.class);
    }

    // ----- addBalance() -----

    @Test
    @DisplayName("addBalance - 한 행이 갱신되면 정상 종료한다")
    void addBalance_oneRowUpdated_succeeds() {
        given(walletRepository.addBalance(MEMBER_ID, 39_000L)).willReturn(1);

        walletService.addBalance(MEMBER_ID, 39_000L);

        verify(walletRepository).addBalance(MEMBER_ID, 39_000L);
    }

    @Test
    @DisplayName("addBalance - 갱신된 행이 없으면 WalletNotFoundException을 던진다 (잔액 증발 방지)")
    void addBalance_noRowUpdated_throwsWalletNotFoundException() {
        given(walletRepository.addBalance(MEMBER_ID, 39_000L)).willReturn(0);

        assertThatThrownBy(() -> walletService.addBalance(MEMBER_ID, 39_000L))
                .isInstanceOf(WalletNotFoundException.class);
    }

    // ----- createWallet() -----

    @Test
    @DisplayName("createWallet - 잔액 0인 지갑을 만들어 회원과 양방향으로 연결한다")
    void createWallet_createsZeroBalanceWalletLinkedToMember() {
        Member member = member();
        given(walletRepository.save(org.mockito.ArgumentMatchers.any(Wallet.class)))
                .willAnswer(invocation -> invocation.getArgument(0));

        walletService.createWallet(member);

        ArgumentCaptor<Wallet> captor = ArgumentCaptor.forClass(Wallet.class);
        verify(walletRepository).save(captor.capture());
        Wallet saved = captor.getValue();
        assertThat(saved.getBalance()).isZero();
        assertThat(saved.getMember()).isSameAs(member);
        assertThat(member.getWallet()).isSameAs(saved);
    }

    private Member member() {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", MEMBER_ID);
        return member;
    }

    private Wallet wallet(Long balance) {
        Wallet wallet = Wallet.builder().member(member()).build();
        ReflectionTestUtils.setField(wallet, "balance", balance);
        return wallet;
    }
}
