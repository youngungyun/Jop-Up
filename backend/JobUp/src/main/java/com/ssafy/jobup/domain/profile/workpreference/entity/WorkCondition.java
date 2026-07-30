package com.ssafy.jobup.domain.profile.workpreference.entity;

import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;

@Entity
@Table(name = "work_condition")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class WorkCondition {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(length = 50, nullable = false, unique = true)
    private String code;

    @Column(length = 50, nullable = false)
    private String details;

    @Builder
    private WorkCondition(String code, String details) {
        this.code = code;
        this.details = details;
    }
}
