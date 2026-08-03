package com.ssafy.jobup.domain.wallet.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.wallet.dto.response.WalletResponse;
import com.ssafy.jobup.domain.wallet.entity.Wallet;
import com.ssafy.jobup.domain.wallet.exception.WalletNotFoundException;
import com.ssafy.jobup.domain.wallet.repository.WalletRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class WalletService {

    private final WalletRepository walletRepository;

    /**
     * 현재 자신의 잔액 조회
     * @param memberId
     * @return
     * @throws WalletNotFoundException
     */
    @Transactional(readOnly = true)
    public WalletResponse getMyBalance(Long memberId) throws
            WalletNotFoundException {
        var wallet = walletRepository.findById(memberId)
                .orElseThrow(() -> new WalletNotFoundException(memberId));
        return new WalletResponse(wallet.getBalance());
    }

    @Transactional
    public Wallet createWallet(Member member) {
        var wallet = Wallet.builder()
                .member(member)
                .build();

        return walletRepository.save(wallet);
    }

    /**
     * 잔액 증가
     * @param workerId
     * @param amount
     * @throws WalletNotFoundException
     */
    @Transactional
    public void addBalance(Long workerId, Long amount) throws WalletNotFoundException {
        // 레이스 컨디션 방지를 위해 네이티브 쿼리로 한 번에 변경
        int updatedRows = walletRepository.addBalance(workerId, amount);
        if (updatedRows == 0) {
            throw new WalletNotFoundException(workerId);
        }
    }

}
