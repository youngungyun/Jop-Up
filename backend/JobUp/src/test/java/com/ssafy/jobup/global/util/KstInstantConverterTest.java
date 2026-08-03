package com.ssafy.jobup.global.util;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

class KstInstantConverterTest {

    @Test
    @DisplayName("toInstant - KST 벽시계 시각을 그에 대응하는 절대 시점으로 변환한다 (UTC보다 9시간 빠름)")
    void toInstant_convertsKstWallClockToInstant() {
        LocalDateTime kst = LocalDateTime.of(2026, 8, 10, 9, 0);

        Instant instant = KstInstantConverter.toInstant(kst);

        assertThat(instant).isEqualTo(Instant.parse("2026-08-10T00:00:00Z"));
    }

    @Test
    @DisplayName("toLocalDateTime - 절대 시점을 KST 벽시계 시각으로 변환한다")
    void toLocalDateTime_convertsInstantToKstWallClock() {
        Instant instant = Instant.parse("2026-08-10T00:00:00Z");

        LocalDateTime kst = KstInstantConverter.toLocalDateTime(instant);

        assertThat(kst).isEqualTo(LocalDateTime.of(2026, 8, 10, 9, 0));
    }

    @Test
    @DisplayName("왕복 변환 - LocalDateTime -> Instant -> LocalDateTime이 원래 값을 보존한다")
    void roundTrip_preservesOriginalValue() {
        LocalDateTime original = LocalDateTime.of(2026, 8, 10, 9, 0);

        LocalDateTime result = KstInstantConverter.toLocalDateTime(KstInstantConverter.toInstant(original));

        assertThat(result).isEqualTo(original);
    }
}
