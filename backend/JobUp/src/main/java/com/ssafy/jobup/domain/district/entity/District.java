package com.ssafy.jobup.domain.district.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 행정구역(시군구) — 관심지역 선택 UI에 제공하는 기준 데이터 (F08).
 * <p>
 * 애플리케이션이 생성·수정하지 않는 읽기 전용 참조 데이터라 빌더·수정 메서드가 없다.
 * 행 추가는 Flyway 마이그레이션으로만 한다 (팀원 전체 DB에 동일하게 반영되도록).
 */
@Entity
@Table(name = "district")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class District {

    // 자연키 — 시군구 코드 자체가 전국 유일이라 별도 인조키(id)를 두지 않는다.
    @Id
    @Column(name = "sigungu_code", columnDefinition = "CHAR(5)")
    private String sigunguCode;

    @Column(nullable = false, length = 20)
    private String sido;

    @Column(nullable = false, length = 40)
    private String sigungu;
}
