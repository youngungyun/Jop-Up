package com.ssafy.jobup.domain.profile.certification.repository;

import com.ssafy.jobup.domain.profile.certification.entity.ProfileCertification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ProfileCertificationRepository extends JpaRepository<ProfileCertification, Long> {

    @EntityGraph(attributePaths = "certification")
    List<ProfileCertification> findByMemberId(Long memberId);

    Optional<ProfileCertification> findByMemberIdAndCertificationId(Long memberId, Long certificationId);
}
