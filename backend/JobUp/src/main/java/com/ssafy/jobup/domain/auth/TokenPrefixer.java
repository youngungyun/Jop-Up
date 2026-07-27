package com.ssafy.jobup.domain.auth;

public abstract class TokenPrefixer {

    public static String maskPrefix(String token) {
        return token.substring(0, Math.min(8, token.length()));
    }
}
