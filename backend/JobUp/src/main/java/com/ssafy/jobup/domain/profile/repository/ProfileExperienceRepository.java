package com.ssafy.jobup.domain.profile.repository;

import com.ssafy.jobup.domain.profile.entity.ProfileExperience;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ProfileExperienceRepository extends JpaRepository<ProfileExperience, Long> {

    List<ProfileExperience> findByMemberId(Long memberId);

    Optional<ProfileExperience> findByIdAndMemberId(Long id, Long memberId);
}
