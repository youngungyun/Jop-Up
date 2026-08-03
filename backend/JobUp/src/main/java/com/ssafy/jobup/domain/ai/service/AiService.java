package com.ssafy.jobup.domain.ai.service;

import com.ssafy.jobup.domain.ai.dto.OcrResponse;
import com.ssafy.jobup.domain.ai.dto.SttResponse;
import com.ssafy.jobup.domain.ai.exception.AiServiceFailedException;
import com.ssafy.jobup.domain.ai.exception.InvalidAiFileException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.multipart.MultipartFile;

import java.util.Locale;
import java.util.Set;

@Slf4j
@Service
public class AiService {
    // FastAPI의 OCR·STT 업로드 제한과 같은 값을 Spring 경계에서도 적용한다.
    private static final long MAX_OCR_FILE_SIZE = 10 * 1024 * 1024;
    private static final long MAX_STT_FILE_SIZE = 25 * 1024 * 1024;

    private static final Set<String> OCR_TYPES = Set.of(
            "application/pdf", "image/jpeg", "image/png", "image/webp"
    );
    private static final Set<String> OCR_SUFFIXES = Set.of(".pdf", ".jpg", ".jpeg", ".png", ".webp");
    private static final Set<String> STT_TYPES = Set.of(
            "audio/aac", "audio/flac", "audio/mpeg", "audio/mp4", "audio/ogg",
            "audio/opus", "audio/wav", "audio/webm", "audio/x-m4a", "audio/x-wav"
    );
    private static final Set<String> STT_SUFFIXES = Set.of(
            ".aac", ".flac", ".m4a", ".mp3", ".ogg", ".opus", ".wav", ".webm"
    );

    private final RestClient restClient;
    private final AiQueueService aiQueueService;

    @Autowired
    public AiService(
            @Qualifier("aiRestClient") RestClient restClient,
            ObjectProvider<AiQueueService> aiQueueServiceProvider) {
        this.restClient = restClient;
        this.aiQueueService = aiQueueServiceProvider.getIfAvailable();
    }

    public AiService(@Qualifier("aiRestClient") RestClient restClient) {
        this.restClient = restClient;
        this.aiQueueService = null;
    }

    public OcrResponse recognizeCertificate(MultipartFile file) {
        validateFile(file, MAX_OCR_FILE_SIZE, OCR_TYPES, OCR_SUFFIXES, "OCR");
        if (aiQueueService != null) {
            return aiQueueService.process(file, AiJobType.OCR, OcrResponse.class);
        }
        return forwardFile("/api/ocr", file, OcrResponse.class, "OCR");
    }

    public SttResponse recognizeSpeech(MultipartFile file) {
        validateFile(file, MAX_STT_FILE_SIZE, STT_TYPES, STT_SUFFIXES, "STT");
        if (aiQueueService != null) {
            return aiQueueService.process(file, AiJobType.STT, SttResponse.class);
        }
        return forwardFile("/api/stt", file, SttResponse.class, "STT");
    }

    /**
     * MIME 타입과 확장자를 함께 검사한다.
     * 둘 중 하나만 신뢰하면 확장자 위장 파일이 FastAPI까지 전달될 수 있다.
     */
    private void validateFile(
            MultipartFile file,
            long maxSize,
            Set<String> allowedTypes,
            Set<String> allowedSuffixes,
            String serviceName) {
        if (file.isEmpty()) {
            throw new InvalidAiFileException("빈 파일은 업로드할 수 없습니다.");
        }
        if (file.getSize() > maxSize) {
            throw new InvalidAiFileException(serviceName + " 파일 크기가 제한을 초과했습니다.");
        }

        String suffix = fileSuffix(file.getOriginalFilename());
        String contentType = file.getContentType();
        // 일부 클라이언트는 Content-Type 없이 파일을 전송하므로 null을 먼저 거른다.
        if (contentType == null || !allowedTypes.contains(contentType) || !allowedSuffixes.contains(suffix)) {
            throw new InvalidAiFileException("지원하지 않는 " + serviceName + " 파일 형식입니다.");
        }
    }

    private <T> T forwardFile(String path, MultipartFile file, Class<T> responseType, String serviceName) {
        HttpHeaders fileHeaders = new HttpHeaders();
        fileHeaders.setContentType(MediaType.parseMediaType(file.getContentType()));

        // MVC RestClient에서 동작하는 표준 multipart 본문이다.
        // MultipartFile의 Resource가 원본 파일명을 보존하므로 FastAPI의 UploadFile 검증을 통과한다.
        MultiValueMap<String, Object> body = new LinkedMultiValueMap<>();
        body.add("file", new HttpEntity<>(file.getResource(), fileHeaders));

        try {
            T response = restClient.post()
                    .uri(path)
                    .contentType(MediaType.MULTIPART_FORM_DATA)
                    .body(body)
                    .retrieve()
                    .body(responseType);
            if (response == null) {
                log.warn("FastAPI {} 응답 본문이 비어 있습니다.", serviceName);
                throw new AiServiceFailedException();
            }
            return response;
        } catch (RestClientResponseException e) {
            log.warn("FastAPI {} 호출 실패: status={}", serviceName, e.getStatusCode().value());
            // FastAPI의 4xx는 사용자가 바꿀 수 있는 파일 문제로 취급한다.
            if (e.getStatusCode().is4xxClientError()) {
                throw new InvalidAiFileException("AI 서비스가 파일을 처리할 수 없습니다.");
            }
            throw new AiServiceFailedException();
        } catch (RestClientException e) {
            // 연결 실패·타임아웃은 FastAPI 장애이므로 상세 원인은 서버 로그에만 남긴다.
            log.warn("FastAPI {} 연결 실패", serviceName, e);
            throw new AiServiceFailedException();
        }
    }

    private String fileSuffix(String filename) {
        if (filename == null) {
            return "";
        }
        int lastDot = filename.lastIndexOf('.');
        return lastDot < 0 ? "" : filename.substring(lastDot).toLowerCase(Locale.ROOT);
    }
}
