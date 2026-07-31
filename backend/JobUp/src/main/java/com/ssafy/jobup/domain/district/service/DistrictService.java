package com.ssafy.jobup.domain.district.service;

import com.ssafy.jobup.domain.district.dto.DistrictResponse;
import com.ssafy.jobup.domain.district.entity.District;
import com.ssafy.jobup.domain.district.repository.DistrictRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class DistrictService {

    private final DistrictRepository districtRepository;

    /** keyword가 비어 있으면 전체, 있으면 시도명·시군구명 부분 일치 검색. */
    @Transactional(readOnly = true)
    public List<DistrictResponse> search(String keyword) {
        String trimmed = (keyword == null) ? "" : keyword.strip();
        List<District> districts = trimmed.isEmpty()
                ? districtRepository.findAllByOrderBySigunguCodeAsc()
                : districtRepository.findTop5BySidoContainingOrSigunguContainingOrderBySigunguCodeAsc(
                        trimmed, trimmed);
        return districts.stream()
                .map(DistrictResponse::from)
                .toList();
    }
}
