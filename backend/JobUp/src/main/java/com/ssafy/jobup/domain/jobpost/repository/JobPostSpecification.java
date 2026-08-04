package com.ssafy.jobup.domain.jobpost.repository;

import com.ssafy.jobup.domain.jobpost.dto.JobPostSearchCondition;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.entity.JobPostCertification;
import com.ssafy.jobup.domain.jobpost.entity.JobPostStatus;
import com.ssafy.jobup.domain.jobpost.entity.JobPostWorkCondition;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;

/** 목록과 Feed가 같은 검색 규칙을 사용하도록 공고 조회 조건을 조합합니다. */
public final class JobPostSpecification {

    private JobPostSpecification() {
    }

    public static Specification<JobPost> search(JobPostSearchCondition condition, LocalDateTime now) {
        return (root, query, criteriaBuilder) -> {
            List<Predicate> predicates = new ArrayList<>();
            List<Predicate> havingPredicates = new ArrayList<>();

            predicates.add(criteriaBuilder.equal(root.get("status"), JobPostStatus.OPEN));
            predicates.add(criteriaBuilder.greaterThan(root.get("applicationDeadline"), now));

            if (!condition.sigunguCodes().isEmpty()) {
                predicates.add(root.get("sigunguCode").in(condition.sigunguCodes()));
            }
            if (condition.keyword() != null && !condition.keyword().isBlank()) {
                String keyword = "%" + condition.keyword().trim().toLowerCase() + "%";
                predicates.add(criteriaBuilder.or(
                        criteriaBuilder.like(criteriaBuilder.lower(root.get("title")), keyword),
                        criteriaBuilder.like(criteriaBuilder.lower(root.get("description")), keyword)
                ));
            }
            if (condition.workStartFrom() != null) {
                predicates.add(criteriaBuilder.greaterThan(root.get("workEndAt"), condition.workStartFrom()));
            }
            if (condition.workStartTo() != null) {
                predicates.add(criteriaBuilder.lessThan(root.get("workStartAt"), condition.workStartTo()));
            }
            if (condition.workStartTimeFrom() != null || condition.workStartTimeTo() != null) {
                Expression<LocalTime> workStartTime = criteriaBuilder.function(
                        "TIME", LocalTime.class, root.get("workStartAt"));
                Expression<LocalTime> workEndTime = criteriaBuilder.function(
                        "TIME", LocalTime.class, root.get("workEndAt"));

                if (condition.workStartTimeFrom() != null) {
                    predicates.add(criteriaBuilder.greaterThan(workEndTime, condition.workStartTimeFrom()));
                }
                if (condition.workStartTimeTo() != null) {
                    predicates.add(criteriaBuilder.lessThan(workStartTime, condition.workStartTimeTo()));
                }
            }
            if (!condition.workConditionIds().isEmpty()) {
                Join<JobPost, JobPostWorkCondition> conditionJoin = root.join("jobPostWorkConditions");
                Expression<Long> conditionId = conditionJoin.get("workCondition").get("id");
                predicates.add(conditionId.in(condition.workConditionIds()));
                havingPredicates.add(criteriaBuilder.equal(
                        criteriaBuilder.countDistinct(conditionId), condition.workConditionIds().size()
                ));
            }
            if (!condition.certificationIds().isEmpty()) {
                Join<JobPost, JobPostCertification> certificationJoin = root.join("jobPostCertifications");
                Expression<Long> certificationId = certificationJoin.get("certification").get("id");
                predicates.add(certificationId.in(condition.certificationIds()));
                havingPredicates.add(criteriaBuilder.equal(
                        criteriaBuilder.countDistinct(certificationId), condition.certificationIds().size()
                ));
            }

            if (!havingPredicates.isEmpty()) {
                query.groupBy(root.get("id"));
                query.having(criteriaBuilder.and(havingPredicates.toArray(Predicate[]::new)));
            }
            query.distinct(true);
            return criteriaBuilder.and(predicates.toArray(Predicate[]::new));
        };
    }
}
