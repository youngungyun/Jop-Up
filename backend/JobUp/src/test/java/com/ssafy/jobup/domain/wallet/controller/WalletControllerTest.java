package com.ssafy.jobup.domain.wallet.controller;

import com.ssafy.jobup.domain.settlement.support.SettlementWebMvcTestSupport;
import com.ssafy.jobup.domain.wallet.dto.response.WalletResponse;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = WalletController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(SettlementWebMvcTestSupport.AuthenticationPrincipalResolverConfig.class)
class WalletControllerTest extends SettlementWebMvcTestSupport {

    @MockitoBean
    private WalletService walletService;

    @Test
    @DisplayName("GET /api/wallet/me - 액세스 토큰의 memberId로 잔액을 조회한다")
    void getMyBalance_usesPrincipalMemberId() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(walletService.getMyBalance(LOGIN_MEMBER_ID)).willReturn(new WalletResponse(486_000L));

        mockMvc.perform(get("/api/wallet/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.balance").value(486_000));

        verify(walletService).getMyBalance(LOGIN_MEMBER_ID);
    }

    @Test
    @DisplayName("GET /api/wallet/me - 정산받은 적 없는 근로자는 잔액 0을 받는다")
    void getMyBalance_neverSettled_returnsZero() throws Exception {
        login(LOGIN_MEMBER_ID);
        given(walletService.getMyBalance(LOGIN_MEMBER_ID)).willReturn(new WalletResponse(0L));

        mockMvc.perform(get("/api/wallet/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.balance").value(0));
    }
}
