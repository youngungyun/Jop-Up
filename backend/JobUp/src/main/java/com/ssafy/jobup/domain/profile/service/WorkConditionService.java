package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.entity.PreferWorkCondition;
import com.ssafy.jobup.domain.profile.entity.WorkCondition;
import com.ssafy.jobup.domain.profile.repository.PreferWorkConditionRepository;
import com.ssafy.jobup.domain.profile.repository.WorkConditionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class WorkConditionService {

    private final PreferWorkConditionRepository preferWorkConditionRepository;
    private final WorkConditionRepository workConditionRepository;
    private final MemberRepository memberRepository;

    /**
     * 전체 근무 조건 목록 리턴
     * @return
     */
    @Transactional(readOnly = true)
    public List<WorkConditionResponse> getWorkConditionList() {
        return workConditionRepository.findAll().stream()
                .map(this::toResponse)
                .toList();
    }

    /**
     * 사용자가 선호하는 근무 조건만 리턴
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<WorkConditionResponse> getPreferWorkConditionList(Long memberId) {
        return preferWorkConditionRepository.findByMemberId(memberId).stream()
                .map(PreferWorkCondition::getWorkCondition)
                .map(this::toResponse)
                .toList();
    }

    /**
     * 사용자의 선호 근무 조건을 전달받은 목록으로 전부 교체
     * @param memberId
     * @param workConditionIdList
     */
    @Transactional
    public void modifyPreferWorkCondition(Long memberId, List<Long> workConditionIdList) {
        // 등록된 선호 근무 조건 전부 삭제
        preferWorkConditionRepository.deleteByMemberId(memberId);

        if (workConditionIdList == null || workConditionIdList.isEmpty()) {
            return;
        }

        var member = memberRepository.getReferenceById(memberId);
        List<WorkCondition> workConditionList = workConditionRepository.findByIdIn(workConditionIdList);

        List<PreferWorkCondition> saveList = workConditionList.stream()
                .map((workCondition) ->
                    PreferWorkCondition.builder()
                            .member(member)
                            .workCondition(workCondition)
                            .build()
                )
                .toList();

        preferWorkConditionRepository.saveAll(saveList);
    }

    private WorkConditionResponse toResponse(WorkCondition workCondition) {
        return new WorkConditionResponse(
                workCondition.getId(),
                workCondition.getCode(),
                workCondition.getDetails()
        );
    }
}
