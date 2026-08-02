package com.ssafy.jobup.domain.trust.support;

import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.trust.entity.TrustScore;

/**
 * trust 도메인 테스트가 공유하는 픽스처.
 * {@code attendance.support.AttendanceFixtures}와 같은 형태를 따른다.
 */
public final class TrustFixtures {

    private TrustFixtures() {
    }

    public static TrustScore trustScore(Long workerId, int score) {
        return TrustScore.builder()
                .worker(AttendanceFixtures.member(workerId))
                .initialScore(score)
                .build();
    }
}
