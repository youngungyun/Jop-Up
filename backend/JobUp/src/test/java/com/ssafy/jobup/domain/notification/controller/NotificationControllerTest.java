package com.ssafy.jobup.domain.notification.controller;

import com.ssafy.jobup.domain.notification.dto.NotificationListResponse;
import com.ssafy.jobup.domain.notification.service.NotificationQueryService;
import com.ssafy.jobup.domain.notification.sse.NotificationSseService;
import com.ssafy.jobup.domain.profile.support.ProfileWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = NotificationController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(ProfileWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class NotificationControllerTest extends ProfileWebMvcTestSupport {

    @MockitoBean
    private NotificationQueryService notificationQueryService;

    @MockitoBean
    private NotificationSseService notificationSseService;

    @Test
    @DisplayName("GET /api/notifications는 로그인 회원의 알림과 읽지 않은 개수를 조회한다")
    void getNotifications_usesAuthenticatedMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(notificationQueryService.getNotifications(LOGIN_MEMBER_ID, 50))
                .willReturn(new NotificationListResponse(List.of(), 3));

        mockMvc.perform(get("/api/notifications"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unreadCount").value(3));
    }

    @Test
    @DisplayName("GET /api/notifications/stream은 Last-Event-ID로 재연결한다")
    void stream_passesLastEventId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(notificationSseService.connect(LOGIN_MEMBER_ID, 12L))
                .willReturn(new SseEmitter());

        mockMvc.perform(get("/api/notifications/stream")
                        .header("Last-Event-ID", "12"))
                .andExpect(status().isOk());

        verify(notificationSseService).connect(LOGIN_MEMBER_ID, 12L);
    }

    @Test
    @DisplayName("PATCH /api/notifications/read-all은 로그인 회원의 알림을 모두 읽음 처리한다")
    void markAllRead_usesAuthenticatedMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);

        mockMvc.perform(patch("/api/notifications/read-all"))
                .andExpect(status().isOk());

        verify(notificationQueryService).markAllRead(LOGIN_MEMBER_ID);
    }
}
