package com.ssafy.jobup.domain.profile.workpreference.repository;

import com.ssafy.jobup.domain.profile.workpreference.entity.WorkTime;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WorkTimeRepository extends JpaRepository<WorkTime, Long> {

    List<WorkTime> findAllByOrderBySortOrderAsc();

    List<WorkTime> findByIdIn(List<Long> workTimeIdList);
}
