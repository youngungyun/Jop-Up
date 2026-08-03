package com.ssafy.jobup.domain.notification.repository;

import com.ssafy.jobup.domain.notification.entity.MemberDeviceToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/** FCM 토큰의 소유권 조회, 회원별 발송 대상 조회, 만료 토큰 삭제를 담당한다. */
public interface MemberDeviceTokenRepository extends JpaRepository<MemberDeviceToken, Long> {

    /** 전역 고유 토큰의 현재 소유자를 확인한다. 재로그인 시 소유권 이전에 사용한다. */
    Optional<MemberDeviceToken> findByToken(String token);

    /** 한 회원이 보유한 모든 기기 토큰을 조회한다. */
    List<MemberDeviceToken> findAllByMemberId(Long memberId);

    /** 로그아웃 시 해당 회원과 정확히 일치하는 토큰 연결만 제거한다. */
    void deleteByMemberIdAndToken(Long memberId, String token);

    /** FCM이 만료됐다고 응답한 토큰을 소유자와 무관하게 정리한다. */
    void deleteByToken(String token);
}
