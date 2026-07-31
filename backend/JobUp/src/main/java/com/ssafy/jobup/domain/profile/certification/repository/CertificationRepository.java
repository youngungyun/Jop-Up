package com.ssafy.jobup.domain.profile.certification.repository;

import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CertificationRepository extends JpaRepository<Certification, Long> {
}
