package com.ssafy.jobup.domain.member.repository;

import com.ssafy.jobup.domain.member.entity.Member;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface MemberRepository extends JpaRepository<Member, Long> {

    boolean existsById(Long id);

    @EntityGraph(attributePaths = "oAuthAccount")
    Optional<Member> findById(Long id);

    Member getReferenceById(Long id);
}
