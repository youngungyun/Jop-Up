package com.ssafy.jobup.domain.ai.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.ssafy.jobup.domain.ai.entity.AiJob;
import com.ssafy.jobup.domain.ai.entity.AiJobStatus;
import com.ssafy.jobup.domain.ai.repository.AiJobRepository;
import org.junit.jupiter.api.Test;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.sqs.SqsClient;
import software.amazon.awssdk.services.sqs.model.Message;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class AiQueueServiceTest {

    @Test
    void successfulWorkerMessageCompletesQueuedJob() throws Exception {
        AiJobRepository repository = mock(AiJobRepository.class);
        AiJob job = new AiJob("job-1", AiJobType.STT, "inputs/job-1/voice.wav");
        when(repository.findById("job-1")).thenReturn(Optional.of(job));
        AiQueueService service = new AiQueueService(
                mock(S3Client.class),
                mock(SqsClient.class),
                repository,
                new ObjectMapper()
        );

        service.acceptResult(Message.builder()
                .body("{\"jobId\":\"job-1\",\"status\":\"SUCCEEDED\","
                        + "\"result\":{\"language\":\"ko\",\"text\":\"안녕하세요\"}}")
                .build());

        assertThat(job.getStatus()).isEqualTo(AiJobStatus.SUCCEEDED);
        assertThat(job.getResultJson()).contains("안녕하세요");
    }
}
