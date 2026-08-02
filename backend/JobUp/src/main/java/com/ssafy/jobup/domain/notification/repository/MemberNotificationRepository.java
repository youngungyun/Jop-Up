package com.ssafy.jobup.domain.notification.repository;

import com.ssafy.jobup.domain.notification.entity.MemberNotification;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

/** 알림 목록, 미수신 복구, 읽음 상태 저장에 필요한 쿼리를 제공한다. */
public interface MemberNotificationRepository extends JpaRepository<MemberNotification, Long> {

    /** 알림 화면에 보여줄 회원별 최신 알림을 제한된 개수만 조회한다. */
    List<MemberNotification> findAllByMemberIdOrderByCreatedAtDesc(Long memberId, Pageable pageable);

    /** Last-Event-ID 이후의 알림을 오래된 순으로 조회해 SSE 연결 공백을 복구한다. */
    List<MemberNotification> findByMemberIdAndIdGreaterThanOrderByIdAsc(Long memberId, Long id);

    /** 알림 ID와 회원 ID를 동시에 조건으로 사용해 읽음 처리 시 소유권을 보장한다. */
    Optional<MemberNotification> findByIdAndMemberId(Long id, Long memberId);

    /** 목록 조회 제한과 무관한 전체 미읽음 개수를 계산한다. */
    long countByMemberIdAndReadAtIsNull(Long memberId);

    /** 현재 회원의 미읽음 알림을 개별 조회 없이 한 번의 벌크 UPDATE로 처리한다. */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
            UPDATE MemberNotification notification
               SET notification.readAt = :readAt
             WHERE notification.memberId = :memberId
               AND notification.readAt IS NULL
            """)
    int markAllRead(@Param("memberId") Long memberId, @Param("readAt") Instant readAt);
}
