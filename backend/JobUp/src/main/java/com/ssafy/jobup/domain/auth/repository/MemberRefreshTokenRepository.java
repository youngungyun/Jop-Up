package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.Optional;

public interface MemberRefreshTokenRepository extends JpaRepository<MemberRefreshToken, Long> {

    @Query("""
        SELECT rt
        FROM MemberRefreshToken rt
        JOIN FETCH rt.member
        WHERE rt.member.id = :memberId AND rt.tokenHash = :tokenHash            
    """)
    Optional<MemberRefreshToken> findByMemberIdAndTokenHash(Long memberId, String tokenHash);

    Optional<MemberRefreshToken> findByTokenHash(String tokenHash);
}
