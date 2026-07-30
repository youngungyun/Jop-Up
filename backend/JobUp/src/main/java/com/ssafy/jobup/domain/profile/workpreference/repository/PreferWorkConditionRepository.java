package com.ssafy.jobup.domain.profile.workpreference.repository;

import com.ssafy.jobup.domain.profile.workpreference.entity.PreferWorkCondition;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface PreferWorkConditionRepository extends JpaRepository<PreferWorkCondition, Long> {

    @EntityGraph(attributePaths = "workCondition")
    List<PreferWorkCondition> findByMemberId(Long memberId);

    @Modifying
    @Query("DELETE FROM PreferWorkCondition p WHERE p.member.id = :memberId")
    void deleteByMemberId(@Param("memberId") Long memberId);
}
