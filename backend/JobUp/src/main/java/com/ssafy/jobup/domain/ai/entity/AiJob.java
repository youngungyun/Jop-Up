package com.ssafy.jobup.domain.ai.entity;

import com.ssafy.jobup.domain.ai.service.AiJobType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Getter
@Entity
@Table(name = "ai_job")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AiJob {

    @Id
    @Column(length = 36, nullable = false)
    private String id;

    @Enumerated(EnumType.STRING)
    @Column(length = 16, nullable = false)
    private AiJobType type;

    @Enumerated(EnumType.STRING)
    @Column(length = 16, nullable = false)
    private AiJobStatus status;

    @Column(name = "input_key", length = 512, nullable = false)
    private String inputKey;

    @Column(name = "result_json", columnDefinition = "LONGTEXT")
    private String resultJson;

    @Column(name = "error_message", length = 1000)
    private String errorMessage;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    public AiJob(String id, AiJobType type, String inputKey) {
        this.id = id;
        this.type = type;
        this.status = AiJobStatus.QUEUED;
        this.inputKey = inputKey;
        this.createdAt = LocalDateTime.now();
        this.updatedAt = createdAt;
    }

    public void succeed(String resultJson) {
        if (status != AiJobStatus.QUEUED) {
            return;
        }
        this.status = AiJobStatus.SUCCEEDED;
        this.resultJson = resultJson;
        this.errorMessage = null;
        this.updatedAt = LocalDateTime.now();
    }

    public void fail(String errorMessage) {
        if (status != AiJobStatus.QUEUED) {
            return;
        }
        this.status = AiJobStatus.FAILED;
        this.errorMessage = errorMessage;
        this.updatedAt = LocalDateTime.now();
    }
}
