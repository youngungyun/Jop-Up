package com.ssafy.jobup.domain.attendance.generator;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.RepeatedTest;
import org.junit.jupiter.api.Test;

import java.util.HashSet;
import java.util.Set;
import java.util.stream.IntStream;

import static org.assertj.core.api.Assertions.assertThat;

class Base32AttendanceCodeGeneratorTest {

    private final Base32AttendanceCodeGenerator base32AttendanceCodeGenerator = new Base32AttendanceCodeGenerator();

    @RepeatedTest(20)
    @DisplayName("생성된 코드는 항상 26자다 (16바이트 Base32 인코딩 후 패딩 제거 기준)")
    void generate_alwaysReturnsLength26() {
        String code = base32AttendanceCodeGenerator.generate();

        assertThat(code).hasSize(26);
    }

    @RepeatedTest(20)
    @DisplayName("생성된 코드는 대문자와 2~7 숫자로만 구성된다 (QR alphanumeric 모드 유지)")
    void generate_onlyContainsUpperCaseAndDigits2To7() {
        String code = base32AttendanceCodeGenerator.generate();

        assertThat(code).matches("^[A-Z2-7]+$");
    }

    @RepeatedTest(20)
    @DisplayName("생성된 코드에는 Base32 패딩 문자(=)가 포함되지 않는다")
    void generate_doesNotContainPaddingCharacter() {
        String code = base32AttendanceCodeGenerator.generate();

        assertThat(code).doesNotContain("=");
    }

    @Test
    @DisplayName("연속 호출 결과는 서로 다르다")
    void generate_consecutiveCalls_returnDifferentValues() {
        String code1 = base32AttendanceCodeGenerator.generate();
        String code2 = base32AttendanceCodeGenerator.generate();

        assertThat(code1).isNotEqualTo(code2);
    }

    @Test
    @DisplayName("많은 횟수를 생성해도 충돌 없이 모두 유일하다 (128비트 엔트로피 회귀 검증)")
    void generate_manyCalls_allUnique() {
        int count = 10_000;

        Set<String> codes = IntStream.range(0, count)
                .mapToObj(i -> base32AttendanceCodeGenerator.generate())
                .collect(java.util.stream.Collectors.toCollection(HashSet::new));

        assertThat(codes).hasSize(count);
    }
}
