package com.ssafy.jobup.domain.ai.service;

import com.ssafy.jobup.domain.ai.exception.InvalidAiFileException;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.web.client.RestClient;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;

class AiServiceTest {

    @Test
    void contentTypeWithoutFile_returnsBadRequestException() {
        AiService aiService = new AiService(mock(RestClient.class));
        MockMultipartFile file = new MockMultipartFile("file", "voice.wav", null, new byte[]{1});

        assertThrows(InvalidAiFileException.class, () -> aiService.recognizeSpeech(file));
    }
}
