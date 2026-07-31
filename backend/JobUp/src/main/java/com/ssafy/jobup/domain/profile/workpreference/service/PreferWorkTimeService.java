package com.ssafy.jobup.domain.profile.workpreference.service;

import com.ssafy.jobup.domain.profile.support.MemberReferenceResolver;
import com.ssafy.jobup.domain.profile.workpreference.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.workpreference.entity.PreferWorkTime;
import com.ssafy.jobup.domain.profile.workpreference.entity.WorkTime;
import com.ssafy.jobup.domain.profile.workpreference.repository.PreferWorkTimeRepository;
import com.ssafy.jobup.domain.profile.workpreference.repository.WorkTimeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.List;

/**
 * 회원별 선호 근무 시간 조회·수정 전담.
 * 전역 카탈로그 조회는 {@link WorkTimeCatalogService} 가 담당한다.
 */
@Service
@RequiredArgsConstructor
public class PreferWorkTimeService {

    private final PreferWorkTimeRepository preferWorkTimeRepository;
    private final WorkTimeRepository workTimeRepository;
    private final MemberReferenceResolver memberReferenceResolver;

    /**
     * 사용자가 선호하는 근무 시간만 sortOrder 기준 오름차순 정렬하여 리턴
     * @param memberId
     * @return
     */
    @Transactional(readOnly = true)
    public List<WorkTimeResponse> getPreferWorkTimeList(Long memberId) {
        return preferWorkTimeRepository.findByMemberId(memberId).stream()
               .map(PreferWorkTime::getWorkTime)
               .sorted(Comparator.comparing(WorkTime::getSortOrder))
               .map(WorkTimeResponse::fromEntity)
               .toList();
    }

    /**
     * 사용자의 선호 근무 시간을 전달받은 목록으로 전부 교체
     * @param memberId
     * @param workTimeIdList
     */
    @Transactional
    public void modifyPreferWorkTime(Long memberId, List<Long> workTimeIdList) {
        // 등록된 선호 근무 시간 전부 삭제
        preferWorkTimeRepository.deleteByMemberId(memberId);

        if (workTimeIdList == null || workTimeIdList.isEmpty()) {
            return;
        }

        var member = memberReferenceResolver.resolve(memberId);
        List<WorkTime> workTimeList = workTimeRepository.findByIdIn(workTimeIdList);

        List<PreferWorkTime> saveList = workTimeList.stream()
                .map((workTime) ->
                    PreferWorkTime.builder()
                            .member(member)
                            .workTime(workTime)
                            .build()
                )
                .toList();

        preferWorkTimeRepository.saveAll(saveList);
    }
}
