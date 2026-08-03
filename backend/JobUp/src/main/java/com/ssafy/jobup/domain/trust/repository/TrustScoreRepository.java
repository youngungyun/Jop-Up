package com.ssafy.jobup.domain.trust.repository;

import com.ssafy.jobup.domain.trust.entity.TrustScore;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TrustScoreRepository extends JpaRepository<TrustScore, Long> {
}
