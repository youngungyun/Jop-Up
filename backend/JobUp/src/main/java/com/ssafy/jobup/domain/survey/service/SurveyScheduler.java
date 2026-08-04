package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.COMPLETED;

/**
 * 상호 평가 설문의 발송·만료를 주기적으로 처리하는 스케줄러.
 *
 * <ul>
 *   <li>발송: 퇴근 완료 후 지연 시간(기본 5분)이 지난 근무에 설문을 보낸다.</li>
 *   <li>만료: 발송 후 유효기간(기본 24시간)이 지나도 미응답인 설문을 최고점으로 채운다.</li>
 * </ul>
 *
 * 대상 목록만 여기서 고르고, 건별 트랜잭션 처리는 {@link SurveyLifecycleService}에 위임한다.
 */
@Slf4j
@Component
public class SurveyScheduler {

    private final AttendanceRecordRepository recordRepository;
    private final SurveyLifecycleService surveyLifecycleService;
    private final Clock clock;
    private final Duration requestDelay;
    private final Duration responseValidity;

    public SurveyScheduler(
            AttendanceRecordRepository recordRepository,
            SurveyLifecycleService surveyLifecycleService,
            Clock clock,
            @Value("${survey.request.after-minutes}") Long requestAfterMinutes,
            @Value("${survey.expiry.hours}") Long expiryHours
    ) {
        this.recordRepository = recordRepository;
        this.surveyLifecycleService = surveyLifecycleService;
        this.clock = clock;
        this.requestDelay = Duration.ofMinutes(requestAfterMinutes);
        this.responseValidity = Duration.ofHours(expiryHours);
    }

    /** 퇴근 완료 후 지연 시간이 지난 근무에 상호 평가 설문을 발송한다. */
    @Scheduled(fixedDelay = 60_000)
    public void requestDueSurveys() {
        Instant threshold = clock.instant().minus(requestDelay);
        List<AttendanceRecord> due = recordRepository
                .findByStatusAndCheckOutAtLessThanEqualAndSurveyRequestedAtIsNull(COMPLETED, threshold);
        for (AttendanceRecord record : due) {
            surveyLifecycleService.requestSurvey(record.getId(), clock.instant());
        }
    }

    /** 발송 후 응답 유효기간이 지난 미응답 설문을 최고점으로 자동 채운다. */
    @Scheduled(fixedDelay = 60_000)
    public void autoFillExpiredSurveys() {
        Instant threshold = clock.instant().minus(responseValidity);
        List<AttendanceRecord> expired = recordRepository.findSurveyExpiredNeedingAutoFill(threshold);
        for (AttendanceRecord record : expired) {
            surveyLifecycleService.autoMaxExpiredSurveys(record.getId());
        }
    }
}
