package com.ssafy.jobup.domain.ai.controller;

import com.ssafy.jobup.domain.ai.dto.OcrResponse;
import com.ssafy.jobup.domain.ai.dto.SttResponse;
import com.ssafy.jobup.domain.ai.service.AiService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/ai")
@RequiredArgsConstructor
public class AiController {
    private final AiService aiService;

    // Flutter는 FastAPI가 아닌 Spring 주소만 호출한다.
    @PostMapping(value = "/ocr", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public OcrResponse recognizeCertificate(@RequestParam("file") MultipartFile file) {
        return aiService.recognizeCertificate(file);
    }

    // 음성 파일은 Spring에서 검증한 뒤 FastAPI STT로 그대로 전달한다.
    @PostMapping(value = "/stt", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public SttResponse recognizeSpeech(@RequestParam("file") MultipartFile file) {
        return aiService.recognizeSpeech(file);
    }
}
