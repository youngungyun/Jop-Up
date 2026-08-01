package com.ssafy.jobup.domain.attendance.support;

import com.ssafy.jobup.domain.attendance.code.entity.AttendanceCode;
import com.ssafy.jobup.domain.attendance.code.entity.CodeType;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;

/**
 * attendance 도메인 테스트가 공유하는 픽스처.
 * {@code profile.support.ProfileFixtures}와 같은 형태를 따른다.
 */
public final class AttendanceFixtures {

    private AttendanceFixtures() {
    }

    public static Member member(Long memberId) {
        Member member = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        ReflectionTestUtils.setField(member, "id", memberId);
        return member;
    }

    public static JobPost jobPost(Long jobPostId, Long employerId) {
        return jobPost(jobPostId, employerId,
                LocalDateTime.of(2026, 8, 10, 9, 0),
                LocalDateTime.of(2026, 8, 10, 18, 0));
    }

    public static JobPost jobPost(Long jobPostId, Long employerId, LocalDateTime workStartAt, LocalDateTime workEndAt) {
        JobPost jobPost = JobPost.builder()
                .employerId(employerId)
                .title("행사 스태프 모집")
                .description("행사장 안내 및 정리")
                .workStartAt(workStartAt)
                .workEndAt(workEndAt)
                .pay(100_000)
                .addressBase("광주광역시 서구 상무중앙로 1")
                .addressDetail("1층")
                .bcode("2914010100")
                .sigunguCode("29140")
                .sido("광주광역시")
                .sigungu("서구")
                .recruitCount(3)
                .applicationDeadline(workStartAt.minusDays(1))
                .build();
        ReflectionTestUtils.setField(jobPost, "id", jobPostId);
        return jobPost;
    }

    public static AttendanceCode attendanceCode(Long id, JobPost jobPost, CodeType codeType, String code) {
        AttendanceCode attendanceCode = AttendanceCode.builder()
                .jobPost(jobPost)
                .codeType(codeType)
                .code(code)
                .build();
        ReflectionTestUtils.setField(attendanceCode, "id", id);
        return attendanceCode;
    }

    public static AttendanceRecord attendanceRecord(Long id, JobPost jobPost, Member worker) {
        AttendanceRecord attendanceRecord = AttendanceRecord.builder()
                .jobPost(jobPost)
                .worker(worker)
                .build();
        ReflectionTestUtils.setField(attendanceRecord, "id", id);
        return attendanceRecord;
    }
}
