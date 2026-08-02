package com.ssafy.jobup.domain.wallet.repository;

import com.ssafy.jobup.domain.wallet.entity.Wallet;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface WalletRepository extends JpaRepository<Wallet, Long> {

    @Modifying(flushAutomatically = true)
    @Query(
    """
    UPDATE Wallet w
        SET w.balance = w.balance + :amount
    WHERE w.memberId = :memberId
    """
    )
    int addBalance(@Param("memberId") Long memberId, @Param("amount") Long amount);

    Optional<Wallet> findById(Long memberId);
}
