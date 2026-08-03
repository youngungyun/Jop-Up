package com.ssafy.jobup.domain.settlement.support;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.settlement.entity.Settlement;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;

/**
 * settlement 도메인 테스트가 공유하는 픽스처.
 * {@code attendance.support.AttendanceFixtures}와 같은 형태를 따른다.
 */
public final class SettlementFixtures {

    private SettlementFixtures() {
    }

    public static Settlement settlement(Long id, AttendanceRecord record, Instant settledAt) {
        return settlement(id, record, record.getJobPost().getPay().longValue(), settledAt);
    }

    public static Settlement settlement(Long id, AttendanceRecord record, Long amount, Instant settledAt) {
        JobPost jobPost = record.getJobPost();
        Member worker = record.getWorker();

        Settlement settlement = Settlement.builder()
                .attendanceRecord(record)
                .jobPost(jobPost)
                .worker(worker)
                .amount(amount)
                .settledAt(settledAt)
                .build();
        ReflectionTestUtils.setField(settlement, "id", id);
        return settlement;
    }
}
