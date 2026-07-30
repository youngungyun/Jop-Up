package com.ssafy.jobup.domain.district.repository;

import com.ssafy.jobup.domain.district.entity.District;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface DistrictRepository extends JpaRepository<District, String> {

    // 코드 순 = 시도별로 묶여 나오는 순서 (코드 앞 2자리가 시도)
    List<District> findAllByOrderBySigunguCodeAsc();

    // 텍스트 검색: 시도명·시군구명 어느 쪽이든 키워드가 포함되면 매칭 (Containing = LIKE %키워드%)
    List<District> findBySidoContainingOrSigunguContainingOrderBySigunguCodeAsc(
            String sidoKeyword, String sigunguKeyword);
}
