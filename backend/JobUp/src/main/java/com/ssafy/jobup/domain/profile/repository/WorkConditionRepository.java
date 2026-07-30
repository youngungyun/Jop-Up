package com.ssafy.jobup.domain.profile.repository;

import com.ssafy.jobup.domain.profile.entity.WorkCondition;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WorkConditionRepository extends JpaRepository<WorkCondition, Long> {

    List<WorkCondition> findAll();

    List<WorkCondition> findByIdIn(List<Long> workConditionIdList);
}
