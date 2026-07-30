package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkConditionRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class WorkConditionCatalogServiceTest {

    @Mock
    private WorkConditionRepository workConditionRepository;

    @InjectMocks
    private WorkConditionCatalogService workConditionCatalogService;

    /**
     * 선호 목록을 건드리지 않는다는 것은 이제 구조가 보장한다 —
     * 이 서비스는 PreferWorkConditionRepository 를 의존하지 않는다.
     */
    @Test
    @DisplayName("getWorkConditionList - 전체 근무 조건 목록을 선호 여부 없이 응답으로 변환한다")
    void getWorkConditionList_returnsCatalogWithoutCheckedFlag() {
        WorkCondition remote = createWorkCondition(1L, "REMOTE", "재택 근무");
        WorkCondition flexible = createWorkCondition(2L, "FLEXIBLE", "유연 근무");
        given(workConditionRepository.findAll()).willReturn(List.of(remote, flexible));

        List<WorkConditionResponse> result = workConditionCatalogService.getWorkConditionList();

        assertThat(result)
                .extracting(WorkConditionResponse::workConditionId,
                        WorkConditionResponse::code,
                        WorkConditionResponse::details)
                .containsExactly(
                        tuple(1L, "REMOTE", "재택 근무"),
                        tuple(2L, "FLEXIBLE", "유연 근무")
                );
    }

    private WorkCondition createWorkCondition(Long id, String code, String details) {
        WorkCondition workCondition = WorkCondition.builder()
                .code(code)
                .details(details)
                .build();
        ReflectionTestUtils.setField(workCondition, "id", id);
        return workCondition;
    }
}
