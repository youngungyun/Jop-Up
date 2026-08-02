package com.ssafy.jobup.domain.notification.service;

import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.notification.entity.MemberDeviceToken;
import com.ssafy.jobup.domain.notification.repository.MemberDeviceTokenRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class DeviceTokenServiceTest {

    @Mock
    private MemberDeviceTokenRepository deviceTokenRepository;

    @Mock
    private MemberRepository memberRepository;

    @InjectMocks
    private DeviceTokenService deviceTokenService;

    @Test
    @DisplayName("새 토큰을 현재 회원에게 등록한다")
    void register_newToken_savesToken() {
        given(memberRepository.existsById(1L)).willReturn(true);
        given(deviceTokenRepository.findByToken("token-a")).willReturn(Optional.empty());

        deviceTokenService.register(1L, "token-a");

        verify(deviceTokenRepository).save(org.mockito.ArgumentMatchers.argThat(token ->
                token.getMemberId().equals(1L) && token.getToken().equals("token-a")));
    }

    @Test
    @DisplayName("다른 회원에게 묶인 동일 토큰은 현재 로그인 회원으로 재할당한다")
    void register_reusedToken_movesOwnership() {
        MemberDeviceToken token = MemberDeviceToken.create(2L, "shared-token");
        given(memberRepository.existsById(1L)).willReturn(true);
        given(deviceTokenRepository.findByToken("shared-token")).willReturn(Optional.of(token));

        deviceTokenService.register(1L, "shared-token");

        assertThat(token.getMemberId()).isEqualTo(1L);
        verify(deviceTokenRepository, never()).save(org.mockito.ArgumentMatchers.any());
    }

    @Test
    @DisplayName("로그아웃 시 현재 회원과 토큰의 연결만 삭제한다")
    void unregister_deletesMemberTokenPair() {
        deviceTokenService.unregister(1L, "token-a");

        verify(deviceTokenRepository).deleteByMemberIdAndToken(1L, "token-a");
    }
}
