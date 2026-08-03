package com.ssafy.jobup.domain.trust.service;

import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.repository.JobPostRepository;
import com.ssafy.jobup.domain.member.repository.MemberRepository;
import com.ssafy.jobup.domain.trust.TrustPolicy;
import com.ssafy.jobup.domain.trust.entity.EventType;
import com.ssafy.jobup.domain.trust.entity.TrustPenaltyEvent;
import com.ssafy.jobup.domain.trust.entity.TrustScore;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.repository.TrustPenaltyEventRepository;
import com.ssafy.jobup.domain.trust.repository.TrustScoreRepository;
import com.ssafy.jobup.domain.trust.support.TrustFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class TrustPenaltyServiceTest {

    private static final Long WORKER_ID = 100L;
    private static final Long JOB_POST_ID = 2L;
    private static final Long EMPLOYER_ID = 10L;

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private JobPostRepository jobPostRepository;

    @Mock
    private TrustScoreRepository trustScoreRepository;

    @Mock
    private TrustPenaltyEventRepository trustPenaltyEventRepository;

    @InjectMocks
    private TrustPenaltyService trustPenaltyService;

    @ParameterizedTest
    @EnumSource(EventType.class)
    @DisplayName("recordPenalty - 이벤트 종류별 감점 폭만큼 점수를 깎고 이벤트를 기록한다")
    void recordPenalty_deductsPointsPerEventType(EventType eventType) {
        TrustScore trustScore = givenNotRecordedYet(50);

        trustPenaltyService.recordPenalty(WORKER_ID, JOB_POST_ID, eventType);

        assertThat(trustScore.getScore()).isEqualTo(50 - eventType.getPoints());

        ArgumentCaptor<TrustPenaltyEvent> captor = ArgumentCaptor.forClass(TrustPenaltyEvent.class);
        verify(trustPenaltyEventRepository).save(captor.capture());
        TrustPenaltyEvent saved = captor.getValue();
        assertThat(saved.getEventType()).isEqualTo(eventType);
        assertThat(saved.getPoints()).isEqualTo(eventType.getPoints());
        assertThat(saved.getWorker().getId()).isEqualTo(WORKER_ID);
        assertThat(saved.getJobPost().getId()).isEqualTo(JOB_POST_ID);
    }

    @Test
    @DisplayName("recordPenalty - 감점 후 점수가 음수가 되지 않는다 (하한 클램프)")
    void recordPenalty_belowMinScore_clampsToMin() {
        TrustScore trustScore = givenNotRecordedYet(EventType.NO_SHOW.getPoints() - 1);

        trustPenaltyService.recordPenalty(WORKER_ID, JOB_POST_ID, EventType.NO_SHOW);

        assertThat(trustScore.getScore()).isEqualTo(TrustPolicy.MIN_TRUST_SCORE);
    }

    @Test
    @DisplayName("recordPenalty - 같은 (근로자, 공고, 종류) 페널티가 이미 있으면 점수를 깎지 않는다 (멱등)")
    void recordPenalty_alreadyRecorded_doesNothing() {
        given(trustPenaltyEventRepository.existsByWorkerIdAndJobPostIdAndEventType(
                WORKER_ID, JOB_POST_ID, EventType.NO_SHOW)).willReturn(true);

        trustPenaltyService.recordPenalty(WORKER_ID, JOB_POST_ID, EventType.NO_SHOW);

        verify(trustPenaltyEventRepository, never()).save(any());
        verify(trustScoreRepository, never()).findById(any());
    }

    @Test
    @DisplayName("recordPenalty - 점수 레코드가 없으면 TrustScoreNotFoundException")
    void recordPenalty_trustScoreNotFound_throws() {
        given(trustPenaltyEventRepository.existsByWorkerIdAndJobPostIdAndEventType(
                WORKER_ID, JOB_POST_ID, EventType.NO_SHOW)).willReturn(false);
        given(memberRepository.getReferenceById(WORKER_ID))
                .willReturn(AttendanceFixtures.member(WORKER_ID));
        given(jobPostRepository.getReferenceById(JOB_POST_ID))
                .willReturn(AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID));
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> trustPenaltyService.recordPenalty(WORKER_ID, JOB_POST_ID, EventType.NO_SHOW))
                .isInstanceOf(TrustScoreNotFoundException.class);
    }

    private TrustScore givenNotRecordedYet(int currentScore) {
        TrustScore trustScore = TrustFixtures.trustScore(WORKER_ID, currentScore);
        given(trustPenaltyEventRepository.existsByWorkerIdAndJobPostIdAndEventType(any(), any(), any()))
                .willReturn(false);
        given(memberRepository.getReferenceById(WORKER_ID))
                .willReturn(AttendanceFixtures.member(WORKER_ID));
        given(jobPostRepository.getReferenceById(JOB_POST_ID))
                .willReturn(AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID));
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.of(trustScore));
        return trustScore;
    }
}
