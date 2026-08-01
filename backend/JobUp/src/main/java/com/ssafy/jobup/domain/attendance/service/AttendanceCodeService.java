package com.ssafy.jobup.domain.attendance.service;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.generator.CodeGenerator;
import com.ssafy.jobup.domain.attendance.repository.AttendanceCodeRepository;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Arrays;

@Service
@RequiredArgsConstructor
public class AttendanceCodeService {

    private final CodeGenerator codeGenerator;
    private final AttendanceCodeRepository attendanceCodeRepository;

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

    private AttendanceCode createAttendanceCode(JobPost jobPost, CodeType codeType) {
        String code = codeGenerator.generate();

        return AttendanceCode.builder()
                .jobPost(jobPost)
                .codeType(codeType)
                .code(code)
                .build();
    }

    private void saveAttendanceCodes(AttendanceCode... codes) {
        attendanceCodeRepository.saveAll(Arrays.asList(codes));
    }

    // TODO: 근로자 확정시 `attendance_record` 테이블에 저장

    // TODO: QR 스캔시 출/퇴근 처리
}
