package com.ssafy.jobup.domain.jobpost.entity;

import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "job_post_work_condition")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class JobPostWorkCondition {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "job_post_id", nullable = false)
    private JobPost jobPost;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "work_condition_id", nullable = false)
    private WorkCondition workCondition;

    private JobPostWorkCondition(JobPost jobPost, WorkCondition workCondition) {
        this.jobPost = jobPost;
        this.workCondition = workCondition;
    }

    static JobPostWorkCondition create(JobPost jobPost, WorkCondition workCondition) {
        return new JobPostWorkCondition(jobPost, workCondition);
    }
}
