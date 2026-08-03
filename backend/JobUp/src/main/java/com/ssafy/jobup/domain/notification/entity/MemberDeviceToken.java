package com.ssafy.jobup.domain.notification.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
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

/**
 * 회원과 앱 설치본의 FCM 등록 토큰을 연결하는 엔티티이다.
 *
 * <p>회원 한 명이 휴대전화와 태블릿 등 여러 기기를 사용할 수 있으므로 토큰을 회원 테이블의
 * 단일 컬럼에 넣지 않고 별도 테이블로 관리한다. 반대로 동일 토큰은 한 시점에 한 회원에게만
 * 속해야 하므로 {@code token}에는 전역 UNIQUE 제약이 있다.</p>
 */
@Entity
@Table(name = "member_device_token")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MemberDeviceToken {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "member_id", nullable = false)
    private Long memberId;

    @Column(nullable = false, unique = true, length = 512)
    private String token;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    private MemberDeviceToken(Long memberId, String token) {
        this.memberId = memberId;
        this.token = token;
    }

    public static MemberDeviceToken create(Long memberId, String token) {
        return new MemberDeviceToken(memberId, token);
    }

    /**
     * 같은 기기에서 다른 회원이 로그인한 경우 토큰 소유자를 새 회원으로 이전한다.
     * 이전 계정의 알림이 현재 사용자 기기에 노출되는 개인정보 사고를 막기 위한 처리이다.
     */
    public void assignTo(Long memberId) {
        this.memberId = memberId;
    }
}
