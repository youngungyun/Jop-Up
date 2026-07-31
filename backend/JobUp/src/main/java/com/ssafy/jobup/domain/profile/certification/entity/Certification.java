package com.ssafy.jobup.domain.profile.certification.entity;

import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import jakarta.persistence.*;

@Entity
@Table(name = "certification")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Getter
public class Certification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(length = 50, nullable = false, unique = true)
    private String name;

    @Builder
    private Certification(String name) {
        this.name = name;
    }
}
