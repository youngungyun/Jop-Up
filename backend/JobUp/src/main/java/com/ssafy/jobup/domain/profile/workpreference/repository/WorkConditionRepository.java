package com.ssafy.jobup.domain.profile.workpreference.repository;

import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WorkConditionRepository extends JpaRepository<WorkCondition, Long> {

    List<WorkCondition> findAll();

    List<WorkCondition> findByIdIn(List<Long> workConditionIdList);
}
