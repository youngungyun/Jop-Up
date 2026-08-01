package com.ssafy.jobup.domain.attendance.code.service;

import com.ssafy.jobup.domain.attendance.code.dto.response.AttendanceCodeResponse;
import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.AttendanceCodeAccessDeniedException;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.generator.CodeGenerator;
import com.ssafy.jobup.domain.attendance.code.repository.AttendanceCodeRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.jobpost.exception.JobPostNotFoundException;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class AttendanceCodeService {

    private final CodeGenerator codeGenerator;
    private final AttendanceCodeRepository codeRepository;
    private final JobPostRepository jobPostRepository;

    /**
     * 해당 공고 및 출근콰 퇴근 코드를 생성하여 DB에 저장
     * 공고 생성 이후에 호출하면 됩니다.
     * @param jobPost 방금 생성한 공고
     */
    @Transactional
    public void saveAttendanceCodes(JobPost jobPost) {
        var checkInCode = createAttendanceCode(jobPost, CodeType.CHECK_IN);
        var checkOutCode = createAttendanceCode(jobPost, CodeType.CHECK_OUT);

        saveAttendanceCodes(checkInCode, checkOutCode);
    }

    /**
     * 현재 공고의 출/퇴근 코드 조회
     * @param jobPostId 조회할 공고
     * @param employerId 멤버 ID
     * @param codeType 출/퇴근 구분
     * @return
     * @throws JobPostNotFoundException 존재하지 않는 공고
     * @throws AttendanceCodeAccessDeniedException 자신이 올린 공고가 아님
     */
    @Transactional(readOnly = true)
    public AttendanceCodeResponse getAttendanceCode(Long jobPostId, Long employerId, CodeType codeType) throws
            JobPostNotFoundException,
            AttendanceCodeAccessDeniedException {
        var jobPost = jobPostRepository.findById(jobPostId)
                .orElseThrow(JobPostNotFoundException::new);

        if (!jobPost.getEmployerId().equals(employerId)) {
            throw new AttendanceCodeAccessDeniedException();
        }

        var attendanceCode = codeRepository.findByJobPostIdAndCodeType(
                jobPostId, codeType)
                .orElseThrow();

        return new AttendanceCodeResponse(attendanceCode.getCode());
    }

    /**
     * 코드를 이용하여 엔티티 조회
     * @param code
     * @return
     * @throws InvalidAttendanceCodeException
     */
    public AttendanceCode getByCode(String code) throws InvalidAttendanceCodeException {
        var attendanceCode = codeRepository.findByCode(code)
                                           .orElseThrow(() -> new InvalidAttendanceCodeException(code));
        if (attendanceCode.getRevokedAt() != null) {
            throw new InvalidAttendanceCodeException(code);
        }
        return attendanceCode;
    }
    private AttendanceCode createAttendanceCode(JobPost jobPost, CodeType codeType) {
        String code = codeGenerator.generate();

        return AttendanceCode.builder()
                .jobPost(jobPost)
                .codeType(codeType)
                .code(code)
                .build();
    }

    private void saveAttendanceCodes(AttendanceCode checkInCode, AttendanceCode checkOutCode) {
        codeRepository.saveAll(List.of(checkInCode, checkOutCode));
    }

}
