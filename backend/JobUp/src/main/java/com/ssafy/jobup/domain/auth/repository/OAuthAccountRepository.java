package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OAuthAccountRepository extends JpaRepository<OAuthAccount, Long> {

    Optional<OAuthAccount> findByMemberId(Long memberId);
}
