package com.ssafy.jobup.domain.notification.controller;

import com.ssafy.jobup.domain.notification.service.DeviceTokenService;
import com.ssafy.jobup.domain.profile.support.ProfileWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = DeviceTokenController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class DeviceTokenControllerTest extends ProfileWebMvcTestSupport {

    @MockitoBean
    private DeviceTokenService deviceTokenService;

    @Test
    @DisplayName("POST /api/device-tokens는 JWT 회원 ID로 토큰을 등록한다")
    void register_usesAuthenticatedMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(post("/api/device-tokens")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"memberId\":1,\"token\":\"device-token\"}"))
                .andExpect(status().isCreated());

        verify(deviceTokenService).register(LOGIN_MEMBER_ID, "device-token");
    }

    @Test
    @DisplayName("다른 회원 ID로 디바이스 토큰을 등록할 수 없다")
    void register_otherMember_returnsForbidden() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(post("/api/device-tokens")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"memberId\":2,\"token\":\"device-token\"}"))
                .andExpect(status().isForbidden());
    }

    @Test
    @DisplayName("DELETE /api/device-tokens는 로그아웃 전 토큰 연결을 해제한다")
    void unregister_deletesToken() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(delete("/api/device-tokens")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"memberId\":1,\"token\":\"device-token\"}"))
                .andExpect(status().isNoContent());

        verify(deviceTokenService).unregister(LOGIN_MEMBER_ID, "device-token");
    }
}
