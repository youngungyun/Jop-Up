package com.ssafy.jobup.domain.profile.certification.repository;

import com.ssafy.jobup.domain.profile.certification.entity.Certification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CertificationRepository extends JpaRepository<Certification, Long> {

    List<Certification> findAllByOrderByNameAsc();
}
