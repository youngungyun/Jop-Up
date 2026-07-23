package com.ssafy.jobup.domain.auth.service;

import org.springframework.stereotype.Service;

@Service
public class AuthService {

    /*
    1. 액세스 토큰 혹은 아이디 토큰과 함께 가입한 Provider를 받음
    2. provider에 따라 provider_user_id 추출
    3. provider와 provider_user_id로 DB에서 조회
    4-1. 이미 있는 회원이면 인증 성공, JWT 발급
    4-2. 없는 회원이면 추가 정보 요청
     */
}
