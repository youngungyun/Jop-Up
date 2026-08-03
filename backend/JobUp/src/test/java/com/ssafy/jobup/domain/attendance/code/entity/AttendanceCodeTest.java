package com.ssafy.jobup.domain.attendance.code.entity;

import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;

class AttendanceCodeTest {

    @Test
    @DisplayName("revoke - revokedAt이 비어있으면 전달받은 시각으로 채운다")
    void revoke_notYetRevoked_setsRevokedAt() {
        JobPost jobPost = AttendanceFixtures.jobPost(1L, 10L);
        AttendanceCode code = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "ABCDEFG");
        Instant revokedAt = Instant.parse("2026-08-09T00:00:00Z");

        code.revoke(revokedAt);

        assertThat(code.getRevokedAt()).isEqualTo(revokedAt);
    }

    @Test
    @DisplayName("revoke - 이미 폐기됐으면 다시 호출해도 최초 폐기 시각을 유지한다")
    void revoke_alreadyRevoked_keepsFirstRevokedAt() {
        JobPost jobPost = AttendanceFixtures.jobPost(1L, 10L);
        AttendanceCode code = AttendanceFixtures.attendanceCode(1L, jobPost, CodeType.CHECK_IN, "ABCDEFG");
        Instant firstRevokedAt = Instant.parse("2026-08-09T00:00:00Z");
        Instant secondRevokedAt = Instant.parse("2026-08-09T05:00:00Z");

        code.revoke(firstRevokedAt);
        code.revoke(secondRevokedAt);

        assertThat(code.getRevokedAt()).isEqualTo(firstRevokedAt);
    }
}
