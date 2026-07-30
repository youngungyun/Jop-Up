package com.ssafy.jobup.global.util;

/**
 * 토큰 원문이 로그·예외 메시지로 새어나가지 않도록 앞부분만 남긴다.
 * <p>
 * domain.auth 와 global.security 양쪽 예외가 모두 쓰므로 global.util 에 둔다.
 */
public final class TokenPrefixer {

    private static final int PREFIX_LENGTH = 8;

    private TokenPrefixer() {
    }

    public static String maskPrefix(String token) {
        if (token == null) {
            return "null";
        }
        return token.substring(0, Math.min(PREFIX_LENGTH, token.length()));
    }
}
