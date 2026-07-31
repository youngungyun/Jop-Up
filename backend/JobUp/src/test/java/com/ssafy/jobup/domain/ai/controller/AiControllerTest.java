package com.ssafy.jobup.domain.ai.controller;

import com.ssafy.jobup.domain.ai.dto.OcrResponse;
import com.ssafy.jobup.domain.ai.dto.SttResponse;
import com.ssafy.jobup.domain.ai.service.AiService;
import com.ssafy.jobup.global.security.AccessTokenVerifier;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = AiController.class)
@AutoConfigureMockMvc(addFilters = false)
class AiControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AiService aiService;

    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    @Test
    void ocrFile_returnsCertificateNames() throws Exception {
        given(aiService.recognizeCertificate(any()))
                .willReturn(new OcrResponse(List.of("정보처리기사")));

        MockMultipartFile file = new MockMultipartFile(
                "file", "certificate.png", "image/png", "image".getBytes()
        );

        mockMvc.perform(multipart("/api/ai/ocr").file(file))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.certificateNames[0]").value("정보처리기사"));
    }

    @Test
    void sttFile_returnsText() throws Exception {
        given(aiService.recognizeSpeech(any()))
                .willReturn(new SttResponse("ko", "안녕하세요"));

        MockMultipartFile file = new MockMultipartFile(
                "file", "voice.wav", "audio/wav", "audio".getBytes()
        );

        mockMvc.perform(multipart("/api/ai/stt").file(file))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.language").value("ko"))
                .andExpect(jsonPath("$.text").value("안녕하세요"));
    }
}
