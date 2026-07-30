package com.ssafy.jobup.domain.profile.repository;

import com.ssafy.jobup.domain.profile.entity.WorkTime;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WorkTImeRepository extends JpaRepository<WorkTime, Long> {

    List<WorkTime> findAllByOrderBySortOrderAsc();

    List<WorkTime> findByIdIn(List<Long> workTimeIdList);
}
