package com.ssafy.jobup.domain.auth.oauth.extractor;

/**
 * OAuth Provider 토큰에서 추출한 사용자 정보
 * @param providerUserId Provider가 발급한 사용자 식별자
 * @param email Provider로부터 받은 사용자 이메일
 */
public record ProviderUserInfo(String providerUserId, String email) {
}
