package com.ssafy.jobup.domain.profile.service;

import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.profile.dto.response.WorkTimeResponse;
import com.ssafy.jobup.domain.profile.entity.PreferWorkTime;
import com.ssafy.jobup.domain.profile.entity.WorkTime;
import com.ssafy.jobup.domain.profile.repository.PreferWorkTimeRepository;
import com.ssafy.jobup.domain.profile.repository.WorkTImeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.List;

@Service
@RequiredArgsConstructor
public class WorkTimeService {

    private final PreferWorkTimeRepository preferWorkTimeRepository;
    private final WorkTImeRepository workTImeRepository;
    private final MemberRepository memberRepository;

    /**
     * 전체 근무 시간 목록을 sortOrder 기준 오름차순으로 리턴
     * @return
     */
    @Transactional(readOnly = true)
    public List<WorkTimeResponse> getWorkTimeList() {
        return workTImeRepository.findAllByOrderBySortOrderAsc().stream()
                .map(this::toResponse)
                .toList();
    }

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
               .map(this::toResponse)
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

        var member = memberRepository.getReferenceById(memberId);
        List<WorkTime> workTimeList = workTImeRepository.findByIdIn(workTimeIdList);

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

    private WorkTimeResponse toResponse(WorkTime workTime) {
        return new WorkTimeResponse(
                workTime.getId(),
                workTime.getCode(),
                workTime.getDetails()
        );
    }
}
