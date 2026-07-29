package com.ssafy.jobup.domain.ai.controller;

import com.ssafy.jobup.domain.ai.dto.OcrResponse;
import com.ssafy.jobup.domain.ai.dto.SttResponse;
import com.ssafy.jobup.domain.ai.service.AiService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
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
@Tag(name = "AI", description = "OCR 자격증명 추출 및 STT 음성 인식 API")
public class AiController {
    private final AiService aiService;

    // Flutter는 FastAPI가 아닌 Spring 주소만 호출한다.
    @Operation(
            summary = "자격증 파일에서 자격증명 추출",
            description = "PDF, JPG/JPEG, PNG, WEBP 파일을 업로드하면 자격증명 목록을 반환합니다. "
                    + "OCR 파일은 10MB 이하여야 합니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "인식 성공. 자격증명이 없으면 빈 목록 반환"),
            @ApiResponse(responseCode = "400", description = "빈 파일, 지원하지 않는 형식 또는 OCR 파일 크기 10MB 초과"),
            @ApiResponse(responseCode = "413", description = "multipart 요청 크기 25MB 초과"),
            @ApiResponse(responseCode = "502", description = "FastAPI AI 서비스 연결 실패, 타임아웃 또는 내부 오류")
    })
    @PostMapping(value = "/ocr", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public OcrResponse recognizeCertificate(
            @Parameter(description = "인식할 자격증 이미지 또는 PDF 파일", required = true)
            @RequestParam("file") MultipartFile file) {
        return aiService.recognizeCertificate(file);
    }

    // 음성 파일은 Spring에서 검증한 뒤 FastAPI STT로 그대로 전달한다.
    @Operation(
            summary = "음성 파일을 텍스트로 변환",
            description = "AAC, FLAC, M4A, MP3, OGG, OPUS, WAV, WEBM 음성 파일을 텍스트로 변환합니다. "
                    + "STT 파일은 25MB 이하여야 합니다."
    )
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "인식 성공. 감지 언어 코드와 변환 텍스트 반환"),
            @ApiResponse(responseCode = "400", description = "빈 파일 또는 지원하지 않는 오디오 형식"),
            @ApiResponse(responseCode = "413", description = "multipart 요청 크기 25MB 초과"),
            @ApiResponse(responseCode = "502", description = "FastAPI AI 서비스 연결 실패, 타임아웃 또는 내부 오류")
    })
    @PostMapping(value = "/stt", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public SttResponse recognizeSpeech(
            @Parameter(description = "텍스트로 변환할 음성 파일", required = true)
            @RequestParam("file") MultipartFile file) {
        return aiService.recognizeSpeech(file);
    }
}
