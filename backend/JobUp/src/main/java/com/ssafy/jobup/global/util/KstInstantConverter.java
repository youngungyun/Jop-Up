package com.ssafy.jobup.global.util;

import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;

public final class KstInstantConverter {

    private static final ZoneId ZONE = ZoneId.of("Asia/Seoul");

    private KstInstantConverter() {}

    public static Instant toInstant(LocalDateTime localDateTime) {
        return localDateTime.atZone(ZONE).toInstant();
    }

    public static LocalDateTime toLocalDateTime(Instant instant) {
        return instant.atZone(ZONE).toLocalDateTime();
    }
}
