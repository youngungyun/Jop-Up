package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.survey.dto.request.EmployerSurveyRequest;
import com.ssafy.jobup.domain.survey.dto.response.EmployerSurveySummaryResponse;
import com.ssafy.jobup.domain.survey.entity.EmployerSurvey;
import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import com.ssafy.jobup.domain.survey.repository.EmployerSurveyRepository;
import com.ssafy.jobup.domain.survey.repository.WorkerSurveyRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.COMPLETED;

@Service
@RequiredArgsConstructor
public class EmployerSurveyService {

    private final EmployerSurveyRepository employerSurveyRepository;
    private final AttendanceRecordRepository recordRepository;
    private final WorkerSurveyRepository workerSurveyRepository;

    @Transactional
    public void submit(Long employerId, EmployerSurveyRequest request) throws
            SurveyNotAllowedException, SurveyAlreadySubmittedException {
        var record = recordRepository.findById(request.attendanceRecordId())
                .orElseThrow(AttendanceRecordNotFoundException::new);

        if (!record.getJobPost().getEmployerId().equals(employerId) ||
            record.getStatus() != COMPLETED) {
            throw new SurveyNotAllowedException();
        }
        if (employerSurveyRepository.existsByAttendanceRecordId(record.getId())) {
            throw new SurveyAlreadySubmittedException();
        }

        // 건너뛰기(skipped)는 응답 포기가 아니라 최고점으로 처리한다 — 미응답 만료 자동 처리와 동일.
        var survey = request.skipped()
                ? EmployerSurvey.autoMax(record)
                : EmployerSurvey.submit(record, request.workedDiligently(),
                request.wouldRehire(), request.arrivedOnTime());

        employerSurveyRepository.save(survey);
    }

    /**
     * 해당 구인자의 설문 결과 조회
     * @param employerId
     * @return
     */
    @Transactional(readOnly = true)
    public EmployerSurveySummaryResponse getSurveySummary(Long employerId) {
        return workerSurveyRepository.getSummary(employerId);
    }
}
