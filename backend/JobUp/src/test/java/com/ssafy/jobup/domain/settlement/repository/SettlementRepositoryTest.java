package com.ssafy.jobup.domain.settlement.repository;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.member.entity.MemberRole;
import com.ssafy.jobup.domain.member.entity.MemberStatus;
import com.ssafy.jobup.domain.settlement.entity.Settlement;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;
import org.springframework.dao.DataIntegrityViolationException;

import java.time.Instant;
import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class SettlementRepositoryTest {

    private static final LocalDateTime WORK_START_AT = LocalDateTime.of(2026, 8, 10, 9, 0);
    private static final Instant SETTLED_AT = Instant.parse("2026-08-10T09:30:00Z");

    @Autowired
    private TestEntityManager em;

    @Autowired
    private SettlementRepository settlementRepository;

    private Member worker;
    private Member employer;

    @BeforeEach
    void setUp() {
        employer = persistMember(MemberRole.EMPLOYER, "김사장");
        worker = persistMember(MemberRole.WORKER, "홍길동");
    }

    @Test
    @DisplayName("uq_settlement_attendance_record - 같은 출퇴근 기록으로 두 번 정산하면 제약 위반으로 막힌다")
    void save_sameAttendanceRecordTwice_violatesUniqueConstraint() {
        AttendanceRecord record = persistRecord(WORK_START_AT);
        settlementRepository.saveAndFlush(settlement(record, SETTLED_AT));

        assertThatThrownBy(() -> settlementRepository.saveAndFlush(settlement(record, SETTLED_AT)))
                .isInstanceOf(DataIntegrityViolationException.class);
    }

    @Test
    @DisplayName("existsByAttendanceRecordId - 정산된 기록이면 true, 아니면 false")
    void existsByAttendanceRecordId_returnsWhetherSettled() {
        AttendanceRecord settled = persistRecord(WORK_START_AT);
        AttendanceRecord notSettled = persistRecord(WORK_START_AT.plusDays(1));
        settlementRepository.saveAndFlush(settlement(settled, SETTLED_AT));

        assertThat(settlementRepository.existsByAttendanceRecordId(settled.getId())).isTrue();
        assertThat(settlementRepository.existsByAttendanceRecordId(notSettled.getId())).isFalse();
    }

    @Test
    @DisplayName("findTop20ByWorkerIdOrderBySettledAtDesc - 본인 정산만 최신순으로 반환한다")
    void findTop20ByWorkerId_returnsOwnSettlementsInDescendingOrder() {
        Member otherWorker = persistMember(MemberRole.WORKER, "김철수");

        settlementRepository.save(settlement(persistRecord(WORK_START_AT), SETTLED_AT));
        settlementRepository.save(settlement(persistRecord(WORK_START_AT.plusDays(1)), SETTLED_AT.plusSeconds(86_400)));
        settlementRepository.save(settlement(persistRecordFor(otherWorker, WORK_START_AT), SETTLED_AT));
        em.flush();
        em.clear();

        List<Settlement> settlements = settlementRepository.findTop20ByWorkerIdOrderBySettledAtDesc(worker.getId());

        assertThat(settlements).hasSize(2);
        assertThat(settlements).extracting(Settlement::getSettledAt)
                .containsExactly(SETTLED_AT.plusSeconds(86_400), SETTLED_AT);
    }

    private Settlement settlement(AttendanceRecord record, Instant settledAt) {
        return Settlement.builder()
                .attendanceRecord(record)
                .jobPost(record.getJobPost())
                .worker(record.getWorker())
                .amount(100_000L)
                .settledAt(settledAt)
                .build();
    }

    private AttendanceRecord persistRecord(LocalDateTime workStartAt) {
        return persistRecordFor(worker, workStartAt);
    }

    private AttendanceRecord persistRecordFor(Member recordWorker, LocalDateTime workStartAt) {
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
                .worker(recordWorker)
                .build();
        em.persist(record);
        return record;
    }

    private Member persistMember(MemberRole role, String name) {
        Member member = Member.builder()
                .role(role)
                .name(name)
                .status(MemberStatus.ACTIVE)
                .build();
        em.persist(member);
        return member;
    }
}
