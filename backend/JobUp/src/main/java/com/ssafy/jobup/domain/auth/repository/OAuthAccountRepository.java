package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.OAuthAccount;
import com.ssafy.jobup.domain.auth.entity.OAuthProvider;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.Optional;

public interface OAuthAccountRepository extends JpaRepository<OAuthAccount, Long> {

    Optional<OAuthAccount> findByMemberId(Long memberId);

    @Query("""
        SELECT ac
        FROM OAuthAccount ac
        JOIN FETCH ac.member
        WHERE ac.provider = :provider AND ac.providerUserId = :providerUserId
    """)
    Optional<OAuthAccount> findByProviderAndProviderUserId(
            OAuthProvider provider, String providerUserId);
}
