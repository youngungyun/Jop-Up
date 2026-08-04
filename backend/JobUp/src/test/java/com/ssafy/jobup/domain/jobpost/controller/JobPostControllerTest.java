package com.ssafy.jobup.domain.jobpost.controller;

import com.ssafy.jobup.domain.jobpost.service.JobPostService;
import com.ssafy.jobup.global.security.AccessTokenVerifier;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = JobPostController.class)
@AutoConfigureMockMvc(addFilters = false)
class JobPostControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private JobPostService jobPostService;

    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    @Test
    @DisplayName("GET /api/job-posts/feed - sigunguCode를 서비스 검색 조건으로 전달한다")
    void feed_sigunguCodeProvided_forwardsSelectedDistrict() throws Exception {
        given(jobPostService.searchByMemberInterest(
                eq(7L), eq("29200"), eq("포장"), isNull(), isNull(),
                isNull(), isNull(), isNull(), isNull()
        )).willReturn(List.of());

        mockMvc.perform(get("/api/job-posts/feed")
                        .param("memberId", "7")
                        .param("sigunguCode", "29200")
                        .param("keyword", "포장"))
                .andExpect(status().isOk())
                .andExpect(content().json("[]"));

        verify(jobPostService).searchByMemberInterest(
                7L, "29200", "포장", null, null,
                null, null, null, null
        );
    }

    @Test
    @DisplayName("GET /api/job-posts/feed - sigunguCode를 생략해도 기존 요청을 허용한다")
    void feed_sigunguCodeMissing_keepsExistingRequestCompatible() throws Exception {
        given(jobPostService.searchByMemberInterest(
                eq(7L), isNull(), isNull(), isNull(), isNull(),
                isNull(), isNull(), isNull(), isNull()
        )).willReturn(List.of());

        mockMvc.perform(get("/api/job-posts/feed").param("memberId", "7"))
                .andExpect(status().isOk())
                .andExpect(content().json("[]"));

        verify(jobPostService).searchByMemberInterest(
                7L, null, null, null, null,
                null, null, null, null
        );
    }
}
