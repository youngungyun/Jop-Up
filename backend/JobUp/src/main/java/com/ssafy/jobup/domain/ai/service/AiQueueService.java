package com.ssafy.jobup.domain.ai.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.ssafy.jobup.domain.ai.entity.AiJob;
import com.ssafy.jobup.domain.ai.entity.AiJobStatus;
import com.ssafy.jobup.domain.ai.exception.AiServiceFailedException;
import com.ssafy.jobup.domain.ai.repository.AiJobRepository;
import jakarta.annotation.PostConstruct;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;
import software.amazon.awssdk.services.s3.model.ServerSideEncryption;
import software.amazon.awssdk.services.sqs.SqsClient;
import software.amazon.awssdk.services.sqs.model.Message;
import software.amazon.awssdk.services.sqs.model.SendMessageRequest;

import java.io.IOException;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
@ConditionalOnProperty(name = "ai.queue.enabled", havingValue = "true")
public class AiQueueService {

    private final S3Client s3Client;
    private final SqsClient sqsClient;
    private final AiJobRepository aiJobRepository;
    private final ObjectMapper objectMapper;

    @Value("${ai.queue.bucket}")
    private String bucket;

    @Value("${ai.queue.job-queue-url}")
    private String jobQueueUrl;

    @Value("${ai.queue.request-timeout-seconds:95}")
    private long requestTimeoutSeconds;

    @Value("${ai.queue.result-poll-interval-millis:500}")
    private long resultPollIntervalMillis;

    @PostConstruct
    void validateConfiguration() {
        if (bucket == null || bucket.isBlank() || jobQueueUrl == null || jobQueueUrl.isBlank()) {
            throw new IllegalStateException(
                    "AI queue mode requires AI_ARTIFACT_BUCKET and AI_JOB_QUEUE_URL"
            );
        }
    }

    public <T> T process(MultipartFile file, AiJobType type, Class<T> responseType) {
        String jobId = UUID.randomUUID().toString();
        String filename = safeFilename(file.getOriginalFilename());
        String inputKey = "inputs/" + jobId + "/" + filename;
        aiJobRepository.save(new AiJob(jobId, type, inputKey));

        try {
            upload(file, inputKey);
            publish(jobId, type, inputKey, filename, file.getContentType());
            return awaitResult(jobId, responseType);
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
            throw new AiServiceFailedException("AI 작업 대기가 중단되었습니다.", error);
        } catch (IOException | RuntimeException error) {
            if (error instanceof AiServiceFailedException aiError) {
                throw aiError;
            }
            log.warn("Could not submit AI job jobId={} type={}", jobId, type, error);
            failIfQueued(jobId, "AI 작업을 전달하지 못했습니다.");
            throw new AiServiceFailedException("AI 작업을 전달하지 못했습니다.", error);
        }
    }

    private void upload(MultipartFile file, String inputKey) throws IOException {
        PutObjectRequest request = PutObjectRequest.builder()
                .bucket(bucket)
                .key(inputKey)
                .contentType(file.getContentType())
                .serverSideEncryption(ServerSideEncryption.AES256)
                .build();
        s3Client.putObject(request, RequestBody.fromBytes(file.getBytes()));
    }

    private void publish(
            String jobId,
            AiJobType type,
            String inputKey,
            String filename,
            String contentType) throws JsonProcessingException {
        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("jobId", jobId);
        payload.put("type", type.name());
        payload.put("bucket", bucket);
        payload.put("key", inputKey);
        payload.put("filename", filename);
        payload.put("contentType", contentType);
        payload.put("cropBody", true);

        sqsClient.sendMessage(SendMessageRequest.builder()
                .queueUrl(jobQueueUrl)
                .messageBody(objectMapper.writeValueAsString(payload))
                .build());
    }

    private <T> T awaitResult(String jobId, Class<T> responseType)
            throws InterruptedException, JsonProcessingException {
        long deadline = System.nanoTime() + Duration.ofSeconds(requestTimeoutSeconds).toNanos();
        while (System.nanoTime() < deadline) {
            AiJob job = aiJobRepository.findById(jobId)
                    .orElseThrow(() -> new AiServiceFailedException("AI 작업 상태를 찾을 수 없습니다."));
            if (job.getStatus() == AiJobStatus.SUCCEEDED) {
                return objectMapper.readValue(job.getResultJson(), responseType);
            }
            if (job.getStatus() == AiJobStatus.FAILED) {
                throw new AiServiceFailedException("AI 처리에 실패했습니다: " + job.getErrorMessage());
            }
            Thread.sleep(resultPollIntervalMillis);
        }
        throw new AiServiceFailedException("AI 처리 시간이 초과되었습니다. 로컬 AI PC 상태를 확인해 주세요.");
    }

    @Transactional
    public void acceptResult(Message message) throws JsonProcessingException {
        JsonNode body = objectMapper.readTree(message.body());
        String jobId = requiredText(body, "jobId");
        AiJob job = aiJobRepository.findById(jobId)
                .orElseThrow(() -> new IllegalArgumentException("Unknown AI job: " + jobId));
        String status = requiredText(body, "status");
        if ("SUCCEEDED".equals(status)) {
            JsonNode result = body.get("result");
            if (result == null || result.isNull()) {
                throw new IllegalArgumentException("AI result is missing: " + jobId);
            }
            job.succeed(objectMapper.writeValueAsString(result));
            return;
        }
        if (!"FAILED".equals(status)) {
            throw new IllegalArgumentException("Unknown AI result status: " + status);
        }
        JsonNode error = body.path("error");
        String messageText = error.path("message").asText("Local AI worker failed");
        job.fail(messageText.substring(0, Math.min(messageText.length(), 1000)));
    }

    private String requiredText(JsonNode body, String field) {
        String value = body.path(field).asText("");
        if (value.isBlank()) {
            throw new IllegalArgumentException("Missing AI result field: " + field);
        }
        return value;
    }

    private void failIfQueued(String jobId, String reason) {
        aiJobRepository.findById(jobId).ifPresent(job -> {
            job.fail(reason);
            aiJobRepository.save(job);
        });
    }

    private String safeFilename(String originalFilename) {
        String value = originalFilename == null ? "input.bin" : originalFilename;
        value = value.replace('\\', '/');
        value = value.substring(value.lastIndexOf('/') + 1);
        value = value.replaceAll("[^a-zA-Z0-9._-]", "_");
        return value.isBlank() ? "input.bin" : value;
    }
}
