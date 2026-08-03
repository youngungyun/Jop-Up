package com.ssafy.jobup.domain.notification.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.Instant;
import java.time.LocalDateTime;

/**
 * 회원에게 생성된 알림 한 건을 영속화하는 엔티티이다.
 *
 * <p>SSE나 FCM 전송 성공 여부와 관계없이 먼저 저장한다. 그 결과 사용자가 푸시를 놓치거나
 * SSE 연결이 끊겨도 알림 목록 조회 및 Last-Event-ID 기반 재전송으로 내용을 복구할 수 있다.</p>
 */
@Entity
@Table(name = "member_notification")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MemberNotification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "member_id", nullable = false)
    private Long memberId;

    @Column(name = "job_post_id")
    private Long jobPostId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 40)
    private NotificationType type;

    @Column(nullable = false, length = 100)
    private String title;

    @Column(nullable = false, length = 500)
    private String body;

    @Column(name = "expires_at")
    private LocalDateTime expiresAt;

    @Column(name = "read_at")
    private Instant readAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    private MemberNotification(
            Long memberId,
            Long jobPostId,
            NotificationType type,
            String title,
            String body,
            LocalDateTime expiresAt
    ) {
        this.memberId = memberId;
        this.jobPostId = jobPostId;
        this.type = type;
        this.title = title;
        this.body = body;
        this.expiresAt = expiresAt;
    }

    public static MemberNotification create(
            Long memberId,
            Long jobPostId,
            NotificationType type,
            String title,
            String body,
            LocalDateTime expiresAt
    ) {
        return new MemberNotification(memberId, jobPostId, type, title, body, expiresAt);
    }

    /**
     * 최초 읽은 시각만 기록한다. 이미 읽은 알림을 다시 열어도 readAt을 변경하지 않아
     * 읽음 처리가 멱등하게 동작한다.
     */
    public void markRead(Instant now) {
        if (readAt == null) {
            readAt = now;
        }
    }
}
