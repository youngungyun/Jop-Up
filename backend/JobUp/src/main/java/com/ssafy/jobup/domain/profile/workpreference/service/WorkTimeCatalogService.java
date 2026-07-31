package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkTimeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * 근무 시간 카탈로그(전역 목록) 조회 전담.
 *
 * <p>선호 근무 시간 수정과 분리한 이유: 카탈로그는 사용자와 무관한 읽기 전용 데이터이고
 * 공개 엔드포인트에서 하루 캐시된다. 회원별 선호 항목과 변경 이유가 전혀 다르므로,
 * 한 클래스에 두면 카탈로그 조회 경로가 회원 관련 의존까지 끌고 다니게 된다.
 */
@Service
@RequiredArgsConstructor
public class WorkTimeCatalogService {

    private final WorkTimeRepository workTimeRepository;

    /**
     * 전체 근무 시간 목록을 sortOrder 기준 오름차순으로 리턴
     */
    @Transactional(readOnly = true)
    public List<WorkTimeResponse> getWorkTimeList() {
        return workTimeRepository.findAllByOrderBySortOrderAsc().stream()
                .map(WorkTimeResponse::fromEntity)
                .toList();
    }
}
