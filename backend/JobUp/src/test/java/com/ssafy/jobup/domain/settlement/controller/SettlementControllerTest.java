package com.ssafy.jobup.domain.settlement.controller;

import com.ssafy.jobup.domain.settlement.dto.response.SettlementResponse;
import com.ssafy.jobup.domain.settlement.service.SettlementService;
import com.ssafy.jobup.domain.settlement.support.SettlementWebMvcTestSupport;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.time.LocalDate;
import java.util.List;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = SettlementController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(SettlementWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class SettlementControllerTest extends SettlementWebMvcTestSupport {

    @MockitoBean
    private SettlementService settlementService;

    @Test
    @DisplayName("GET /api/settlement/me - 액세스 토큰의 memberId로 정산 내역을 조회한다")
    void getMySettlements_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(settlementService.getMySettlements(LOGIN_MEMBER_ID)).willReturn(List.of(
                new SettlementResponse("신창동 꽃가게 포장", LocalDate.of(2026, 7, 20), 39_000L)
        ));

        mockMvc.perform(get("/api/settlement/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].jobTitle").value("신창동 꽃가게 포장"))
                .andExpect(jsonPath("$[0].workDate").value("2026-07-20"))
                .andExpect(jsonPath("$[0].amount").value(39_000));

        verify(settlementService).getMySettlements(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/settlement/me - 응답에 status·pendingAmount 같은 '정산 예정' 필드는 없다")
    void getMySettlements_hasNoPendingFields() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(settlementService.getMySettlements(LOGIN_MEMBER_ID)).willReturn(List.of(
                new SettlementResponse("신창동 꽃가게 포장", LocalDate.of(2026, 7, 20), 39_000L)
        ));

        mockMvc.perform(get("/api/settlement/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].status").doesNotExist())
                .andExpect(jsonPath("$[0].pendingAmount").doesNotExist());
    }

    @Test
    @DisplayName("GET /api/settlement/me - 정산 내역이 없으면 빈 배열을 반환한다")
    void getMySettlements_noSettlements_returnsEmptyArray() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(settlementService.getMySettlements(LOGIN_MEMBER_ID)).willReturn(List.of());

        mockMvc.perform(get("/api/settlement/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$").isArray())
                .andExpect(jsonPath("$").isEmpty());
    }
}
