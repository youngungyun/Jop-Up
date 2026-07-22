package com.ssafy.jobup.domain.auth.repository;

import com.ssafy.jobup.domain.auth.entity.MemberRefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemberRefreshTokenRepository extends JpaRepository<MemberRefreshToken, Long> {
}
