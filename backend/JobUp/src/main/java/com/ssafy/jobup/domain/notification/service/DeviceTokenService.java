package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.auth.exception.MemberNotFoundException;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.notification.entity.MemberDeviceToken;
import com.ssafy.jobup.domain.notification.repository.MemberDeviceTokenRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * 회원과 FCM 기기 토큰의 생명주기를 관리한다.
 *
 * <p>토큰은 앱 재설치, 데이터 초기화, FCM 정책 등에 따라 변경될 수 있으므로 회원의
 * 고정 속성이 아닌 별도 자원으로 취급한다. 등록은 반복 호출해도 같은 결과가 되며,
 * 로그아웃과 FCM 만료 응답을 통해 더 이상 사용하지 않는 연결을 제거한다.</p>
 */
@Service
@RequiredArgsConstructor
public class DeviceTokenService {

    private final MemberDeviceTokenRepository deviceTokenRepository;
    private final MemberRepository memberRepository;

    /**
     * 현재 로그인 회원에게 FCM 토큰을 등록한다.
     *
     * <p>동일한 회원·토큰으로 여러 번 호출하면 기존 행을 그대로 사용하므로 멱등하다.
     * 동일 토큰이 다른 회원에게 이미 연결돼 있으면 소유자를 현재 회원으로 이전한다.
     * 공용 기기에서 이전 계정의 알림이 새 사용자에게 노출되는 일을 막기 위함이다.</p>
     */
    @Transactional
    public void register(Long memberId, String token) {
        if (!memberRepository.existsById(memberId)) {
            throw new MemberNotFoundException();
        }

        deviceTokenRepository.findByToken(token)
                .ifPresentOrElse(
                        existing -> existing.assignTo(memberId),
                        () -> deviceTokenRepository.save(MemberDeviceToken.create(memberId, token))
                );
    }

    /** 로그아웃하는 회원과 해당 기기 토큰의 연결만 제거한다. 이미 없어도 정상 종료한다. */
    @Transactional
    public void unregister(Long memberId, String token) {
        deviceTokenRepository.deleteByMemberIdAndToken(memberId, token);
    }

    /** 회원이 사용하는 모든 기기 토큰을 조회해 다기기 푸시 발송에 제공한다. */
    @Transactional(readOnly = true)
    public List<String> getTokens(Long memberId) {
        return deviceTokenRepository.findAllByMemberId(memberId).stream()
                .map(MemberDeviceToken::getToken)
                .toList();
    }

    /** FCM이 UNREGISTERED로 응답한 만료 토큰을 즉시 삭제한다. */
    @Transactional
    public void removeInvalidToken(String token) {
        deviceTokenRepository.deleteByToken(token);
    }
}
