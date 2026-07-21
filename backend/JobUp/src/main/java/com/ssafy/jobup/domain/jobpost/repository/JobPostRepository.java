package com.ssafy.jobup.domain.jobpost.repository;

import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

/**
 * 공고 저장소. JpaRepository를 상속하면 save/findById/findAll/delete 등 기본 CRUD가 자동 제공된다.
 * 메서드 이름 규칙(Query Method)만 지키면 Spring Data JPA가 쿼리를 만들어 준다.
 */
public interface JobPostRepository extends JpaRepository<JobPost, Long> {

    // 구직자 탐색(F08~F12): 특정 시군구의 모집 중 공고를 근무 시작 빠른 순으로.
    // → SELECT * FROM job_post WHERE sigungu_code = ? AND status = ? ORDER BY work_start_at ASC
    List<JobPost> findBySigunguCodeAndStatusOrderByWorkStartAtAsc(String sigunguCode, JobPostStatus status);
}
