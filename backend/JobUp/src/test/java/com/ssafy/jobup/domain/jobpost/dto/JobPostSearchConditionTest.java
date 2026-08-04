package com.ssafy.jobup.domain.jobpost.dto;

import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class JobPostSearchConditionTest {

    @Test
    void 검색_태그_ID의_중복과_null은_제거한다() {
        JobPostSearchCondition condition = new JobPostSearchCondition(
                Arrays.asList("29200", null, "29200"),
                null,
                Arrays.asList(1L, null, 1L, 2L),
                List.of(3L, 3L),
                null,
                null,
                null,
                null
        );

        assertThat(condition.sigunguCodes()).containsExactly("29200");
        assertThat(condition.workConditionIds()).containsExactly(1L, 2L);
        assertThat(condition.certificationIds()).containsExactly(3L);
    }
}
