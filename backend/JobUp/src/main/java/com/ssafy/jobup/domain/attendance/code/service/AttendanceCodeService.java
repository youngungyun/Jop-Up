package com.ssafy.jobup.domain.attendance.code.service;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.code.exception.InvalidAttendanceCodeException;
import com.ssafy.jobup.domain.attendance.generator.CodeGenerator;
import com.ssafy.jobup.domain.attendance.code.repository.AttendanceCodeRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class AttendanceCodeService {

    private final CodeGenerator codeGenerator;
    private final AttendanceCodeRepository codeRepository;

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
