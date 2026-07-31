package com.ssafy.jobup.domain.profile.workpreference.repository;

import com.ssafy.jobup.domain.profile.workpreference.entity.PreferWorkTime;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface PreferWorkTimeRepository extends JpaRepository<PreferWorkTime, Long> {

    @EntityGraph(attributePaths = "workTime")
    List<PreferWorkTime> findByMemberId(Long memberId);

    @Modifying
    @Query("DELETE FROM PreferWorkTime p WHERE p.member.id = :memberId")
    void deleteByMemberId(@Param("memberId") Long memberId);
}
