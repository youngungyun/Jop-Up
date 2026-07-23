package com.ssafy.jobup.domain.member.repository;

import com.ssafy.jobup.domain.member.entity.Member;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemberRepository extends JpaRepository<Member, Long> {

    boolean existsByPhone(String phone);
}
