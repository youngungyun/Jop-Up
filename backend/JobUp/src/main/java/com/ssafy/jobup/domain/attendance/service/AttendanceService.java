package com.ssafy.jobup.domain.attendance.service;
import com.ssafy.jobup.domain.attendance.AttendanceTimeValidator;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.code.service.AttendanceCodeService;
import com.ssafy.jobup.domain.attendance.dto.response.AttendanceResultResponse;
import com.ssafy.jobup.domain.attendance.exception.AttendanceAlreadyCompletedException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNoShowException;
import com.ssafy.jobup.domain.attendance.exception.AttendanceNotCheckedInException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.service.AttendanceRecordService;
import com.ssafy.jobup.domain.settlement.service.SettlementService;
import com.ssafy.jobup.domain.survey.service.SurveyLifecycleService;
import com.ssafy.jobup.domain.trust.service.TrustScoreService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import static com.ssafy.jobup.domain.attendance.code.entity.CodeType.CHECK_IN;
import static com.ssafy.jobup.domain.attendance.code.entity.CodeType.CHECK_OUT;
import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.COMPLETED;

@Service
@RequiredArgsConstructor
public class AttendanceService {

    private final AttendanceCodeService codeService;
    private final AttendanceRecordService recordService;
    private final SettlementService settlementService;
    private final TrustScoreService trustScoreService;
    private final SurveyLifecycleService surveyLifecycleService;

    /**
     * 출퇴근 처리
     * @param workerId 처리할 근로자 ID
     * @param code 코드
     * @return 처리 결과 응답 DTO
     * @throws AttendanceAlreadyCompletedException
     * @throws AttendanceNotCheckedInException
     * @throws AttendanceNoShowException
     */
    @Transactional
    public AttendanceResultResponse attendance(Long workerId, String code) throws
            AttendanceAlreadyCompletedException,
            AttendanceNotCheckedInException,
            AttendanceNoShowException {
        var attendanceCode = codeService.getByCode(code);
        CodeType codeType = attendanceCode.getCodeType();
        Long jobPostId = attendanceCode.getJobPost().getId();

        var record = switch (codeType) {
            case CHECK_IN -> recordService.checkIn(workerId, jobPostId);
            case CHECK_OUT -> recordService.checkOut(workerId, jobPostId);
        };

        // 퇴근시 즉시 정산
        if (codeType == CHECK_OUT && record.getStatus() == COMPLETED) {
            // 정산 처리 된 경우에만 신뢰 점수 상승
            if (settlementService.settle(record)) {
                trustScoreService.addTrustScore(workerId);
            }
            // 상호 평가 설문도 퇴근 즉시 발송한다(기존엔 스케줄러가 약 5분 뒤 발송).
            // requestSurvey는 멱등이고 알림은 커밋 후 발송돼, 스케줄러가 남아 있어도 중복되지 않는다.
            surveyLifecycleService.requestSurvey(record.getId(), record.getCheckOutAt());
        }

        return new AttendanceResultResponse(
                codeType,
                record.getStatus(),
                codeType == CHECK_IN ?
                        record.getCheckInAt() :
                        record.getCheckOutAt()
        );
    }
}
