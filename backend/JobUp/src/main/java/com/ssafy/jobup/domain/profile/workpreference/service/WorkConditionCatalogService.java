package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkConditionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * 근무 조건 카탈로그(전역 목록) 조회 전담.
 * 분리 이유는 {@link WorkTimeCatalogService} 와 같다.
 */
@Service
@RequiredArgsConstructor
public class WorkConditionCatalogService {

    private final WorkConditionRepository workConditionRepository;

    /**
     * 전체 근무 조건 목록 리턴
     */
    @Transactional(readOnly = true)
    public List<WorkConditionResponse> getWorkConditionList() {
        return workConditionRepository.findAll().stream()
                .map(WorkConditionResponse::fromEntity)
                .toList();
    }
}
