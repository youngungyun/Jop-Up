package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.support.MemberReferenceResolver;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkConditionResponse;
import com.ssafy.jobup.domain.profile.workpreference.entity.PreferWorkCondition;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkCondition;
import com.ssafy.jobup.domain.profile.workpreference.repository.PreferWorkConditionRepository;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkConditionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * 회원별 선호 근무 조건 조회·수정 전담.
 * 전역 카탈로그 조회는 {@link WorkConditionCatalogService} 가 담당한다.
 *
 * <p>{@link PreferWorkTimeService} 와 구조가 같지만 제네릭으로 묶지 않는다.
 * JPA 엔티티 두 종류를 감싸는 추상화는 각 서비스가 자기 엔티티만 아는 지금보다
 * 읽기 어려워지고, 두 기능이 앞으로 같은 방향으로 변한다는 보장도 없다.
 */
@Service
@RequiredArgsConstructor
public class PreferWorkConditionService {

    private final PreferWorkConditionRepository preferWorkConditionRepository;
    private final WorkConditionRepository workConditionRepository;
    private final MemberReferenceResolver memberReferenceResolver;

    /**
     * 사용자가 선호하는 근무 조건만 리턴
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<WorkConditionResponse> getPreferWorkConditionList(Long memberId) {
        return preferWorkConditionRepository.findByMemberId(memberId).stream()
                .map(PreferWorkCondition::getWorkCondition)
                .map(WorkConditionResponse::fromEntity)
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

        var member = memberReferenceResolver.resolve(memberId);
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
}
