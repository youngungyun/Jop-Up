package com.ssafy.jobup.domain.attendance.generator;

import org.apache.commons.codec.binary.Base32;
import org.springframework.stereotype.Component;

import java.security.SecureRandom;

@Component
public class Base32AttendanceCodeGenerator implements CodeGenerator {

    private static final SecureRandom RANDOM = new SecureRandom();
    private static final Base32 BASE32 = new Base32();

    /**
     * SecureRandom으로 얻은 16바이트를 Base32로 인코딩
     * QR 코드의 alphanumeric 모드를 위해 '='를 삭제
     * @return
     */
    @Override
    public String generate() {
        byte[] bytes = new byte[16];
        RANDOM.nextBytes(bytes);
        return BASE32.encodeAsString(bytes).replace("=", "");
    }
}
