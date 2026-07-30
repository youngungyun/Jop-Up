package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.entity.PreferWorkCondition;
import com.ssafy.jobup.domain.profile.entity.WorkCondition;
import com.ssafy.jobup.domain.profile.repository.PreferWorkConditionRepository;
import com.ssafy.jobup.domain.profile.repository.WorkConditionRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class WorkConditionServiceTest {

    private static final Long MEMBER_ID = 1L;

    @Mock
    private PreferWorkConditionRepository preferWorkConditionRepository;

    @Mock
    private WorkConditionRepository workConditionRepository;

    @Mock
    private MemberRepository memberRepository;

    @InjectMocks
    private WorkConditionService workConditionService;

    @Captor
    private ArgumentCaptor<List<PreferWorkCondition>> preferWorkConditionListCaptor;

    @Test
    @DisplayName("getWorkConditionList - 전체 근무 조건 목록을 선호 여부 없이 응답으로 변환한다")
    void getWorkConditionList_returnsCatalogWithoutCheckedFlag() {
        WorkCondition remote = createWorkCondition(1L, "REMOTE", "재택 근무");
        WorkCondition flexible = createWorkCondition(2L, "FLEXIBLE", "유연 근무");
        given(workConditionRepository.findAll()).willReturn(List.of(remote, flexible));

        List<WorkConditionResponse> result = workConditionService.getWorkConditionList();

        assertThat(result)
                .extracting(WorkConditionResponse::workConditionId,
                        WorkConditionResponse::code,
                        WorkConditionResponse::details)
                .containsExactly(
                        tuple(1L, "REMOTE", "재택 근무"),
                        tuple(2L, "FLEXIBLE", "유연 근무")
                );
        verify(preferWorkConditionRepository, never()).findByMemberId(any());
    }

    @Test
    @DisplayName("getPreferWorkConditionList - 선호 근무 조건을 id, 코드, 세부 내용을 담은 응답으로 변환한다")
    void getPreferWorkConditionList_mapsToResponse() {
        Member member = createMember(MEMBER_ID);
        WorkCondition first = createWorkCondition(1L, "REMOTE", "재택 근무");
        WorkCondition second = createWorkCondition(2L, "FLEXIBLE", "유연 근무");
        given(preferWorkConditionRepository.findByMemberId(MEMBER_ID))
                .willReturn(List.of(createPreferWorkCondition(member, first), createPreferWorkCondition(member, second)));

        List<WorkConditionResponse> result = workConditionService.getPreferWorkConditionList(MEMBER_ID);

        assertThat(result)
                .extracting(WorkConditionResponse::workConditionId,
                        WorkConditionResponse::code,
                        WorkConditionResponse::details)
                .containsExactly(
                        tuple(1L, "REMOTE", "재택 근무"),
                        tuple(2L, "FLEXIBLE", "유연 근무")
                );
    }

    @Test
    @DisplayName("getPreferWorkConditionList - 선호하는 근무 조건이 없으면 빈 리스트를 반환한다")
    void getPreferWorkConditionList_noPreferences_returnsEmptyList() {
        given(preferWorkConditionRepository.findByMemberId(MEMBER_ID)).willReturn(List.of());

        List<WorkConditionResponse> result = workConditionService.getPreferWorkConditionList(MEMBER_ID);

        assertThat(result).isEmpty();
    }

    @Test
    @DisplayName("modifyPreferWorkCondition - 기존 선호를 모두 삭제하고 전달받은 ID 목록으로 교체한다")
    void modifyPreferWorkCondition_replacesWithGivenWorkConditionIds() {
        Member member = createMember(MEMBER_ID);
        WorkCondition remote = createWorkCondition(1L, "REMOTE", "재택 근무");
        given(memberRepository.getReferenceById(MEMBER_ID)).willReturn(member);
        given(workConditionRepository.findByIdIn(List.of(1L))).willReturn(List.of(remote));

        workConditionService.modifyPreferWorkCondition(MEMBER_ID, List.of(1L));

        verify(preferWorkConditionRepository).deleteByMemberId(MEMBER_ID);
        verify(preferWorkConditionRepository).saveAll(preferWorkConditionListCaptor.capture());
        List<PreferWorkCondition> saved = preferWorkConditionListCaptor.getValue();
        assertThat(saved).hasSize(1);
        assertThat(saved.get(0).getMember()).isEqualTo(member);
        assertThat(saved.get(0).getWorkCondition()).isEqualTo(remote);
    }

    @Test
    @DisplayName("modifyPreferWorkCondition - 빈 목록이면 기존 선호만 삭제하고 저장은 수행하지 않는다")
    void modifyPreferWorkCondition_emptyIdList_deletesOnlyAndSkipsSave() {
        workConditionService.modifyPreferWorkCondition(MEMBER_ID, List.of());

        verifyDeletedWithoutSave();
    }

    @Test
    @DisplayName("modifyPreferWorkCondition - ID 목록이 null이면 기존 선호만 삭제하고 저장은 수행하지 않는다")
    void modifyPreferWorkCondition_nullIdList_deletesOnlyAndSkipsSave() {
        workConditionService.modifyPreferWorkCondition(MEMBER_ID, null);

        verifyDeletedWithoutSave();
    }

    private void verifyDeletedWithoutSave() {
        verify(preferWorkConditionRepository).deleteByMemberId(MEMBER_ID);
        verify(memberRepository, never()).getReferenceById(any());
        verify(workConditionRepository, never()).findByIdIn(anyList());
        verify(preferWorkConditionRepository, never()).saveAll(any());
    }

    private PreferWorkCondition createPreferWorkCondition(Member member, WorkCondition workCondition) {
        return PreferWorkCondition.builder()
                .member(member)
                .workCondition(workCondition)
                .build();
    }

    private WorkCondition createWorkCondition(Long id, String code, String details) {
        WorkCondition workCondition = WorkCondition.builder()
                .code(code)
                .details(details)
                .build();
        ReflectionTestUtils.setField(workCondition, "id", id);
        return workCondition;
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
