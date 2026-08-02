package com.ssafy.jobup.domain.attendance.record.repository;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.record.entity.AttendanceStatus;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;

import java.time.Instant;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class AttendanceRecordRepositoryTest {

    private static final LocalDateTime THRESHOLD = LocalDateTime.of(2026, 8, 10, 10, 0);

    @Autowired
    TestEntityManager em;

    @Autowired
    private AttendanceRecordRepository recordRepository;

    @Test
    @DisplayName("markNoShowForExpired - NOT_STARTED이고 workStartAt이 threshold보다 이르면 NO_SHOW로 바꾼다")
    void markNoShowForExpired_notStartedBeforeThreshold_marksNoShow() {
        Long recordId = persistRecord(THRESHOLD.minusHours(2));

        int marked = recordRepository.markNoShowForExpired(THRESHOLD);
        em.clear();

        assertThat(marked).isEqualTo(1);
        assertThat(recordRepository.findById(recordId).orElseThrow().getStatus())
                .isEqualTo(AttendanceStatus.NO_SHOW);
    }

    @Test
    @DisplayName("markNoShowForExpired - workStartAt이 threshold보다 늦으면 그대로 둔다")
    void markNoShowForExpired_notStartedAfterThreshold_doesNotChange() {
        Long recordId = persistRecord(THRESHOLD.plusHours(2));

        int marked = recordRepository.markNoShowForExpired(THRESHOLD);
        em.clear();

        assertThat(marked).isEqualTo(0);
        assertThat(recordRepository.findById(recordId).orElseThrow().getStatus())
                .isEqualTo(AttendanceStatus.NOT_STARTED);
    }

    @Test
    @DisplayName("markNoShowForExpired - workStartAt이 threshold와 정확히 같으면 그대로 둔다 (경계 미포함, < 사용)")
    void markNoShowForExpired_exactlyAtThreshold_doesNotChange() {
        Long recordId = persistRecord(THRESHOLD);

        int marked = recordRepository.markNoShowForExpired(THRESHOLD);
        em.clear();

        assertThat(marked).isEqualTo(0);
        assertThat(recordRepository.findById(recordId).orElseThrow().getStatus())
                .isEqualTo(AttendanceStatus.NOT_STARTED);
    }

    @Test
    @DisplayName("markNoShowForExpired - NOT_STARTED가 아니면 workStartAt이 지났어도 건드리지 않는다")
    void markNoShowForExpired_alreadyInProgress_doesNotChange() {
        Long recordId = persistRecord(THRESHOLD.minusHours(2));
        AttendanceRecord record = recordRepository.findById(recordId).orElseThrow();
        record.checkIn(Instant.now());
        em.flush();
        em.clear();

        int marked = recordRepository.markNoShowForExpired(THRESHOLD);
        em.clear();

        assertThat(marked).isEqualTo(0);
        assertThat(recordRepository.findById(recordId).orElseThrow().getStatus())
                .isEqualTo(AttendanceStatus.IN_PROGRESS);
    }

    private Long persistRecord(LocalDateTime workStartAt) {
        Member employer = Member.builder()
                .role(MemberRole.EMPLOYER)
                .name("김사장")
                .status(MemberStatus.ACTIVE)
                .build();
        em.persist(employer);

        Member worker = Member.builder()
                .role(MemberRole.WORKER)
                .name("홍길동")
                .status(MemberStatus.ACTIVE)
                .build();
        em.persist(worker);

        JobPost jobPost = JobPost.builder()
                .employerId(employer.getId())
                .title("행사 스태프 모집")
                .description("행사장 안내 및 정리")
                .workStartAt(workStartAt)
                .workEndAt(workStartAt.plusHours(4))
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
        em.persist(jobPost);

        AttendanceRecord record = AttendanceRecord.builder()
                .jobPost(jobPost)
                .worker(worker)
                .build();
        em.persistAndFlush(record);
        em.clear();

        return record.getId();
    }
}
