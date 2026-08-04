package com.ssafy.jobup.domain.notification;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 신청·승계·공고 도메인이 알림 인프라에 발송을 요청할 때 사용하는 단일 진입점이다.
 *
 * <p>이 인터페이스는 도메인과 알림 구현 사이의 경계를 명확히 하기 위한 포트이다.
 * 도메인은 "언제, 누구에게, 어떤 종류의 알림이 필요한지"를 판단하고, 알림 모듈은
 * 알림 내역 저장, 문구 생성, SSE 인앱 전달, FCM 푸시 전달을 책임진다.</p>
 *
 * <p><strong>실패 정책:</strong> 알림은 부가 기능이므로 저장·SSE·FCM 처리에 실패하더라도
 * 신청, 취소, 승계 같은 본 업무 트랜잭션이 롤백되어서는 안 된다. 따라서 구현체는 알림
 * 처리 중 발생한 예외를 호출자에게 전파하지 않고 내부 로그로 남겨야 한다.</p>
 */
public interface NotificationSender {

    /**
     * 취소 또는 노쇼로 공석이 발생하여 대기자에게 승계 기회를 제안한다.
     *
     * @param memberId 제안을 받을 대기자 회원 ID. 대기 선두 선정은 호출하는 도메인의 책임이다.
     * @param jobPostId 대상 공고 ID. 알림 모듈은 이 값으로 공고 제목 등 표시 정보를 조회한다.
     * @param expiresAt 제안 수락 마감시각. 시한이 있는 행동 요구이므로 반드시 전달한다.
     */
    void notifySuccessionOffer(Long memberId, Long jobPostId, LocalDateTime expiresAt);

    /**
     * 구인자가 공고 취소를 완료한 뒤 영향을 받는 모든 회원에게 취소 사실을 알린다.
     *
     * @param memberIds 확정자와 대기자를 합친 수신자 ID 목록. 대상 계산은 호출 도메인의 책임이다.
     * @param jobPostId 취소된 공고 ID
     */
    void notifyJobPostCanceled(List<Long> memberIds, Long jobPostId);

    /**
     * 마감이 임박했지만 정원이 채워지지 않은 공고를 구인자에게 경고한다.
     *
     * @param employerId 경고를 받을 구인자 회원 ID
     * @param jobPostId 모집 인원이 부족한 공고 ID
     */
    void notifyUnfilledWarning(Long employerId, Long jobPostId);

    /**
     * 대기열 변동(이탈·승격)으로 순번이 바뀐 대기자들에게 화면 갱신 신호를 보낸다.
     *
     * <p><strong>휘발성:</strong> 알림이 아니라 갱신 트리거이므로 구현체는 내역 저장과
     * FCM 발송 없이 SSE로만 전달해야 한다. 놓친 클라이언트는 다음 조회로 따라잡는다.</p>
     *
     * @param memberIds 순번이 영향받은 대기자 회원 ID 목록. 대상 계산은 호출 도메인의 책임이다.
     * @param jobPostId 대기열이 움직인 공고 ID
     */
    void notifyQueueChanged(List<Long> memberIds, Long jobPostId);

    /**
     * 퇴근이 완료된 근무의 근로자·구인자에게 상호 평가 설문 작성을 요청한다.
     *
     * @param memberIds 설문을 작성할 근로자와 구인자 ID 목록. 대상 계산은 호출 도메인의 책임이다.
     * @param jobPostId 평가 대상 근무 공고 ID. 알림 모듈은 이 값으로 공고 제목 등 표시 정보를 조회한다.
     */
    void notifySurveyRequest(List<Long> memberIds, Long jobPostId);
}
