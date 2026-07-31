package com.ssafy.jobup.domain.profile.introduction.repository;

import com.ssafy.jobup.domain.profile.introduction.entity.ProfileIntroduction;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface ProfileIntroductionRepository extends JpaRepository<ProfileIntroduction, Long> {
    Optional<ProfileIntroduction> findByMemberId(Long memberId);
}
