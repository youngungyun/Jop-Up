package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.entity.DayType;
import com.ssafy.jobup.domain.profile.entity.PreferWorkTime;
import com.ssafy.jobup.domain.profile.entity.WorkTime;
import com.ssafy.jobup.domain.profile.repository.PreferWorkTimeRepository;
import com.ssafy.jobup.domain.profile.repository.WorkTImeRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class WorkTimeServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private PreferWorkTimeRepository preferWorkTimeRepository;

    @Mock
    private WorkTImeRepository workTImeRepository;

    @Mock
    private MemberRepository memberRepository;

    @InjectMocks
    private WorkTimeService workTimeService;

    @Captor
    private ArgumentCaptor<List<PreferWorkTime>> preferWorkTimeListCaptor;

    @Test
    @DisplayName("getWorkTimeList - 전체 근무 시간 목록을 선호 여부 없이 응답으로 변환한다")
    void getWorkTimeList_returnsCatalogWithoutCheckedFlag() {
        WorkTime morning = createWorkTime(1L, "MORNING", "오전 근무", 1, DayType.WEEKDAY);
        WorkTime afternoon = createWorkTime(2L, "AFTERNOON", "오후 근무", 2, DayType.WEEKDAY);
        given(workTImeRepository.findAllByOrderBySortOrderAsc())
                .willReturn(List.of(morning, afternoon));

        List<WorkTimeResponse> result = workTimeService.getWorkTimeList();

        assertThat(result)
                .extracting(WorkTimeResponse::workTimeId, WorkTimeResponse::code, WorkTimeResponse::details)
                .containsExactly(
                        tuple(1L, "MORNING", "오전 근무"),
                        tuple(2L, "AFTERNOON", "오후 근무")
                );
        verify(preferWorkTimeRepository, never()).findByMemberId(any());
    }

    @Test
    @DisplayName("getPreferWorkTimeList - 선호 근무 시간을 sortOrder 오름차순으로 정렬해 응답으로 변환한다")
    void getPreferWorkTimeList_sortsBySortOrderAndMapsToResponse() {
        Member member = createMember(MEMBER_ID);
        WorkTime later = createWorkTime(1L, "AFTERNOON", "오후 근무", 2, DayType.WEEKDAY);
        WorkTime earlier = createWorkTime(2L, "MORNING", "오전 근무", 1, DayType.WEEKDAY);
        given(preferWorkTimeRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of(createPreferWorkTime(member, later), createPreferWorkTime(member, earlier)));

        List<WorkTimeResponse> result = workTimeService.getPreferWorkTimeList(MEMBER_ID);

        assertThat(result)
                .extracting(WorkTimeResponse::workTimeId, WorkTimeResponse::code, WorkTimeResponse::details)
                .containsExactly(
                        tuple(2L, "MORNING", "오전 근무"),
                        tuple(1L, "AFTERNOON", "오후 근무")
                );
    }

    @Test
    @DisplayName("getPreferWorkTimeList - 선호하는 근무 시간이 없으면 빈 리스트를 반환한다")
    void getPreferWorkTimeList_noPreferences_returnsEmptyList() {
        given(preferWorkTimeRepository.findByMemberId(MEMBER_ID)).willReturn(List.of());

        List<WorkTimeResponse> result = workTimeService.getPreferWorkTimeList(MEMBER_ID);

        assertThat(result).isEmpty();
    }

    @Test
    @DisplayName("modifyPreferWorkTime - 기존 선호를 모두 삭제하고 전달받은 ID 목록으로 교체한다")
    void modifyPreferWorkTime_replacesWithGivenWorkTimeIds() {
        Member member = createMember(MEMBER_ID);
        WorkTime morning = createWorkTime(1L, "MORNING", "오전 근무", 1, DayType.WEEKDAY);
        given(memberRepository.getReferenceById(MEMBER_ID)).willReturn(member);
        given(workTImeRepository.findByIdIn(List.of(1L))).willReturn(List.of(morning));

        workTimeService.modifyPreferWorkTime(MEMBER_ID, List.of(1L));

        verify(preferWorkTimeRepository).deleteByMemberId(MEMBER_ID);
        verify(preferWorkTimeRepository).saveAll(preferWorkTimeListCaptor.capture());
        List<PreferWorkTime> saved = preferWorkTimeListCaptor.getValue();
        assertThat(saved).hasSize(1);
        assertThat(saved.get(0).getMember()).isEqualTo(member);
        assertThat(saved.get(0).getWorkTime()).isEqualTo(morning);
    }

    @Test
    @DisplayName("modifyPreferWorkTime - 빈 목록이면 기존 선호만 삭제하고 저장은 수행하지 않는다")
    void modifyPreferWorkTime_emptyIdList_deletesOnlyAndSkipsSave() {
        workTimeService.modifyPreferWorkTime(MEMBER_ID, List.of());

        verifyDeletedWithoutSave();
    }

    @Test
    @DisplayName("modifyPreferWorkTime - ID 목록이 null이면 기존 선호만 삭제하고 저장은 수행하지 않는다")
    void modifyPreferWorkTime_nullIdList_deletesOnlyAndSkipsSave() {
        workTimeService.modifyPreferWorkTime(MEMBER_ID, null);

        verifyDeletedWithoutSave();
    }

    private void verifyDeletedWithoutSave() {
        verify(preferWorkTimeRepository).deleteByMemberId(MEMBER_ID);
        verify(memberRepository, never()).getReferenceById(any());
        verify(workTImeRepository, never()).findByIdIn(anyList());
        verify(preferWorkTimeRepository, never()).saveAll(any());
    }

    private PreferWorkTime createPreferWorkTime(Member member, WorkTime workTime) {
        return PreferWorkTime.builder()
                .member(member)
                .workTime(workTime)
                .build();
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

    private Member createMember(Long memberId) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }
}
