package com.ssafy.jobup.domain.interestdistrict.repository;

import com.ssafy.jobup.domain.interestdistrict.entity.InterestDistrict;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface InterestDistrictRepository extends JpaRepository<InterestDistrict, Long> {

    List<InterestDistrict> findAllByMemberId(Long memberId);

    // 멱등 등록용 — 같은 (회원, 시군구)가 이미 있으면 그 행을 그대로 쓴다.
    Optional<InterestDistrict> findByMemberIdAndSigunguCode(Long memberId, String sigunguCode);
}
