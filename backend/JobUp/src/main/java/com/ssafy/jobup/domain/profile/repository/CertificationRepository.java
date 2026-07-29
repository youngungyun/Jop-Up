package com.ssafy.jobup.domain.profile.repository;

import com.ssafy.jobup.domain.profile.entity.Certification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CertificationRepository extends JpaRepository<Certification, Long> {

    List<Certification> findAll();

    Certification getReferenceById(Long id);
}
