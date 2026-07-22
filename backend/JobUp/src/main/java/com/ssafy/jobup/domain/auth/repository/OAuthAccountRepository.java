package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OAuthAccountRepository extends JpaRepository<OAuthAccount, Long> {
}
