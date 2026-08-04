package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.survey.dto.response.PendingSurveyResponse;
import com.ssafy.jobup.domain.survey.entity.SurveyRole;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;

/**
 * 로그인 회원이 아직 작성하지 않은 상호 평가 설문(평가 대기) 목록을 조회한다.
 * 한 회원이 근로자·구인자 양쪽으로 대기 항목을 가질 수 있어 두 결과를 합쳐 내려준다.
 */
@Service
public class SurveyQueryService {

    private final AttendanceRecordRepository recordRepository;
    private final Duration responseValidity;

    public SurveyQueryService(
            AttendanceRecordRepository recordRepository,
            @Value("${survey.expiry.hours}") Long expiryHours
    ) {
        this.recordRepository = recordRepository;
        this.responseValidity = Duration.ofHours(expiryHours);
    }

    @Transactional(readOnly = true)
    public List<PendingSurveyResponse> findPendingSurveys(Long memberId) {
        List<PendingSurveyResponse> pending = new ArrayList<>();
        for (AttendanceRecord record : recordRepository.findWorkerPendingSurveys(memberId)) {
            pending.add(toResponse(record, SurveyRole.WORKER));
        }
        for (AttendanceRecord record : recordRepository.findEmployerPendingSurveys(memberId)) {
            pending.add(toResponse(record, SurveyRole.EMPLOYER));
        }
        return pending;
    }

    private PendingSurveyResponse toResponse(AttendanceRecord record, SurveyRole role) {
        return new PendingSurveyResponse(
                record.getId(),
                record.getJobPost().getId(),
                record.getJobPost().getTitle(),
                role,
                record.getSurveyRequestedAt().plus(responseValidity)
        );
    }
}
