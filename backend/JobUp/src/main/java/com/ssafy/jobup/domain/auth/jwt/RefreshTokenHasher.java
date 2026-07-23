package com.ssafy.jobup.domain.auth.jwt;

import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Base64;

@Component
public class RefreshTokenHasher {

    public String hash(String token) {
        MessageDigest messageDigest = createMessageDigest();
        byte[] hashed = messageDigest.digest(token.getBytes(StandardCharsets.UTF_8));
        return Base64.getEncoder().encodeToString(hashed);
    }

    private MessageDigest createMessageDigest() {
        try {
            return MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException e) {
            // SHA-256은 JCA 표준에서 모든 구현체가 반드시 지원해야 하는 알고리즘이라 발생할 수 없다.
            throw new IllegalStateException(e);
        }
    }
}
