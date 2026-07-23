package com.ssafy.jobup.domain.auth.jwt;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Base64;

import static org.assertj.core.api.Assertions.assertThat;

class RefreshTokenHasherTest {

    private final RefreshTokenHasher refreshTokenHasher = new RefreshTokenHasher();

    @Test
    @DisplayName("같은 토큰을 해싱하면 항상 같은 결과가 나온다")
    void hash_sameToken_returnsSameHash() {
        String token = "refresh-token";

        String hash1 = refreshTokenHasher.hash(token);
        String hash2 = refreshTokenHasher.hash(token);

        assertThat(hash1).isEqualTo(hash2);
    }

    @Test
    @DisplayName("다른 토큰을 해싱하면 다른 결과가 나온다")
    void hash_differentToken_returnsDifferentHash() {
        String hash1 = refreshTokenHasher.hash("refresh-token-1");
        String hash2 = refreshTokenHasher.hash("refresh-token-2");

        assertThat(hash1).isNotEqualTo(hash2);
    }

    @Test
    @DisplayName("해시 결과는 Base64로 디코딩했을 때 SHA-256 다이제스트 길이인 32바이트다")
    void hash_returnsBase64EncodedSha256Digest() {
        String hash = refreshTokenHasher.hash("refresh-token");

        byte[] decoded = Base64.getDecoder().decode(hash);

        assertThat(decoded).hasSize(32);
    }

    @Test
    @DisplayName("해시 결과에는 원본 토큰 값이 그대로 포함되지 않는다")
    void hash_doesNotContainOriginalToken() {
        String token = "refresh-token";

        String hash = refreshTokenHasher.hash(token);

        assertThat(hash).doesNotContain(token);
    }
}
