package com.ssafy.jobup.domain.survey.service;

import com.ssafy.jobup.domain.attendance.exception.AttendanceRecordNotFoundException;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.attendance.record.repository.AttendanceRecordRepository;
import com.ssafy.jobup.domain.survey.dto.request.WorkerSurveyRequest;
import com.ssafy.jobup.domain.survey.entity.WorkerSurvey;
import com.ssafy.jobup.domain.survey.exception.SurveyAlreadySubmittedException;
import com.ssafy.jobup.domain.survey.exception.SurveyNotAllowedException;
import com.ssafy.jobup.domain.survey.repository.WorkerSurveyRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import static com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus.COMPLETED;

@Service
@RequiredArgsConstructor
public class WorkerSurveyService {

    private final WorkerSurveyRepository workerSurveyRepository;
    private final AttendanceRecordRepository recordRepository;

    @Transactional
    public void submit(Long workerId, WorkerSurveyRequest request) throws
            SurveyNotAllowedException, SurveyAlreadySubmittedException{
        var record = recordRepository.findById(request.attendanceRecordId())
                .orElseThrow(AttendanceRecordNotFoundException::new);

        // 본인의 근무가 아니거나 아직 퇴근 전
        if (!record.getWorker().getId().equals(workerId) ||
            record.getStatus() != COMPLETED) {
            throw new SurveyNotAllowedException();
        }
        if (workerSurveyRepository.existsByAttendanceRecordId(record.getId())) {
            throw new SurveyAlreadySubmittedException();
        }

        // 건너뛰기(skipped)는 응답 포기가 아니라 최고점으로 처리한다 — 미응답 만료 자동 처리와 동일.
        var survey = request.skipped()
                ? WorkerSurvey.autoMax(record)
                : WorkerSurvey.submit(record, request.jobMatchedPosting(),
                request.finishedOnTime(), request.wasFriendly());

        workerSurveyRepository.save(survey);
    }
}
