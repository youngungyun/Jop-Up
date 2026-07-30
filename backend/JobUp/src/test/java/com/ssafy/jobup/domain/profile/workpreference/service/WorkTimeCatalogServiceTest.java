package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.entity.DayType;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkTime;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkTimeRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.BDDMockito.given;

@ExtendWith(MockitoExtension.class)
class WorkTimeCatalogServiceTest {

    @Mock
    private WorkTimeRepository workTimeRepository;

    @InjectMocks
    private WorkTimeCatalogService workTimeCatalogService;

    /**
     * 카탈로그 조회가 선호 목록을 건드리지 않는다는 것은 이제 검증 대상이 아니다 —
     * 이 서비스는 PreferWorkTimeRepository 를 의존조차 하지 않으므로 구조적으로 불가능하다.
     */
    @Test
    @DisplayName("getWorkTimeList - 전체 근무 시간 목록을 선호 여부 없이 응답으로 변환한다")
    void getWorkTimeList_returnsCatalogWithoutCheckedFlag() {
        WorkTime morning = createWorkTime(1L, "MORNING", "오전 근무", 1, DayType.WEEKDAY);
        WorkTime afternoon = createWorkTime(2L, "AFTERNOON", "오후 근무", 2, DayType.WEEKDAY);
        given(workTimeRepository.findAllByOrderBySortOrderAsc())
                .willReturn(List.of(morning, afternoon));

        List<WorkTimeResponse> result = workTimeCatalogService.getWorkTimeList();

        assertThat(result)
                .extracting(WorkTimeResponse::workTimeId, WorkTimeResponse::code, WorkTimeResponse::details)
                .containsExactly(
                        tuple(1L, "MORNING", "오전 근무"),
                        tuple(2L, "AFTERNOON", "오후 근무")
                );
    }

    private WorkTime createWorkTime(Long id, String code, String details, Integer sortOrder, DayType dayType) {
        WorkTime workTime = WorkTime.builder()
                .code(code)
                .details(details)
                .sortOrder(sortOrder)
                .dayType(dayType)
                .startTime(LocalTime.of(9, 0))
                .endTime(LocalTime.of(18, 0))
                .build();
        ReflectionTestUtils.setField(workTime, "id", id);
        return workTime;
    }
}
