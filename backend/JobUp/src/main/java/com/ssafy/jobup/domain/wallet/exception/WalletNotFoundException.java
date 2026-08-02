package com.ssafy.jobup.domain.wallet.exception;

public class WalletNotFoundException extends RuntimeException {
    public WalletNotFoundException(Long memberId) {
        super("지갑을 찾을 수 없습니다: %d".formatted(memberId));
    }
}
