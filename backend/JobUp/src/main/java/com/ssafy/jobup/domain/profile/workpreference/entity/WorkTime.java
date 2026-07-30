package com.ssafy.jobup.domain.profile.workpreference.entity;

import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;
import java.time.LocalTime;

@Entity
@Table(name = "work_time")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class WorkTime {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(length = 50, nullable = false, unique = true)
    private String code;

    @Column(length = 50, nullable = false)
    private String details;

    @Column(nullable = false, comment = "정렬을 위한 컬럼")
    private Integer sortOrder;

    @Enumerated(EnumType.STRING)
    @Column(name = "day_type", nullable = false)
    private DayType dayType;

    @Column(name = "start_time", nullable = false)
    private LocalTime startTime;

    @Column(name = "end_time", nullable = false)
    private LocalTime endTime;

    @Builder
    private WorkTime(String code, String details, Integer sortOrder,
                     DayType dayType, LocalTime startTime, LocalTime endTime) {
        this.code = code;
        this.details = details;
        this.sortOrder = sortOrder;
        this.dayType = dayType;
        this.startTime = startTime;
        this.endTime = endTime;
    }
}
