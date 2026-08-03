package com.ssafy.jobup.domain.ai.service;

import jakarta.annotation.PostConstruct;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import software.amazon.awssdk.services.sqs.SqsClient;
import software.amazon.awssdk.services.sqs.model.DeleteMessageRequest;
import software.amazon.awssdk.services.sqs.model.Message;
import software.amazon.awssdk.services.sqs.model.ReceiveMessageRequest;

@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "ai.queue.enabled", havingValue = "true")
public class AiResultQueueConsumer {

    private final SqsClient sqsClient;
    private final AiQueueService aiQueueService;

    @Value("${ai.queue.result-queue-url}")
    private String resultQueueUrl;

    @PostConstruct
    void validateConfiguration() {
        if (resultQueueUrl == null || resultQueueUrl.isBlank()) {
            throw new IllegalStateException("AI queue mode requires AI_RESULT_QUEUE_URL");
        }
    }

    @Scheduled(fixedDelayString = "${ai.queue.result-poll-delay-millis:1000}")
    public void poll() {
        try {
            var response = sqsClient.receiveMessage(ReceiveMessageRequest.builder()
                    .queueUrl(resultQueueUrl)
                    .maxNumberOfMessages(10)
                    .waitTimeSeconds(1)
                    .visibilityTimeout(30)
                    .build());
            for (Message message : response.messages()) {
                consume(message);
            }
        } catch (RuntimeException error) {
            log.warn("Could not poll AI result queue", error);
        }
    }

    private void consume(Message message) {
        try {
            aiQueueService.acceptResult(message);
            sqsClient.deleteMessage(DeleteMessageRequest.builder()
                    .queueUrl(resultQueueUrl)
                    .receiptHandle(message.receiptHandle())
                    .build());
        } catch (Exception error) {
            log.warn("Could not consume AI result message messageId={}", message.messageId(), error);
        }
    }
}
