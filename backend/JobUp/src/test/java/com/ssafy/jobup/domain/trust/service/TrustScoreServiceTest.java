package com.ssafy.jobup.domain.trust.service;

import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.trust.TrustPolicy;
import com.ssafy.jobup.domain.trust.entity.TrustScore;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.repository.TrustScoreRepository;
import com.ssafy.jobup.domain.trust.support.TrustFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class TrustScoreServiceTest {

    private static final Long WORKER_ID = 100L;

    @Mock
    private TrustScoreRepository trustScoreRepository;

    @InjectMocks
    private TrustScoreService trustScoreService;

    // ----- createScore() -----

    @Test
    @DisplayName("createScore - 초기 점수로 신뢰 점수를 만들고 회원과 연결한다")
    void createScore_savesWithInitialScore() {
        Member worker = AttendanceFixtures.member(WORKER_ID);
        given(trustScoreRepository.save(any(TrustScore.class))).willAnswer(call -> call.getArgument(0));

        trustScoreService.createScore(worker);

        ArgumentCaptor<TrustScore> captor = ArgumentCaptor.forClass(TrustScore.class);
        verify(trustScoreRepository).save(captor.capture());
        TrustScore saved = captor.getValue();
        assertThat(saved.getScore()).isEqualTo(TrustPolicy.INITIAL_TRUST_SCORE);
        assertThat(saved.getWorker()).isSameAs(worker);
        assertThat(worker.getTrustScore()).isSameAs(saved);
    }

    // ----- getMyTrustScore() -----

    @Test
    @DisplayName("getMyTrustScore - 저장된 점수를 그대로 반환한다")
    void getMyTrustScore_returnsStoredScore() {
        given(trustScoreRepository.findById(WORKER_ID))
                .willReturn(Optional.of(TrustFixtures.trustScore(WORKER_ID, 42)));

        var response = trustScoreService.getMyTrustScore(WORKER_ID);

        assertThat(response.trustScore()).isEqualTo(42);
    }

    @Test
    @DisplayName("getMyTrustScore - 점수 레코드가 없으면 TrustScoreNotFoundException")
    void getMyTrustScore_notFound_throws() {
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> trustScoreService.getMyTrustScore(WORKER_ID))
                .isInstanceOf(TrustScoreNotFoundException.class);
    }

    // ----- addTrustScore() -----

    @Test
    @DisplayName("addTrustScore - 정상 퇴근하면 점수가 상승한다")
    void addTrustScore_increasesScore() {
        TrustScore trustScore = TrustFixtures.trustScore(WORKER_ID, 50);
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.of(trustScore));

        trustScoreService.addTrustScore(WORKER_ID);

        assertThat(trustScore.getScore()).isEqualTo(50 + TrustPolicy.ADD_TRUST_SCORE);
    }

    @Test
    @DisplayName("addTrustScore - 이미 최대 점수면 더 오르지 않는다 (상한 클램프)")
    void addTrustScore_atMaxScore_staysAtMax() {
        TrustScore trustScore = TrustFixtures.trustScore(WORKER_ID, TrustPolicy.MAX_TRUST_SCORE);
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.of(trustScore));

        trustScoreService.addTrustScore(WORKER_ID);

        assertThat(trustScore.getScore()).isEqualTo(TrustPolicy.MAX_TRUST_SCORE);
    }

    @Test
    @DisplayName("addTrustScore - 점수 레코드가 없으면 TrustScoreNotFoundException")
    void addTrustScore_notFound_throws() {
        given(trustScoreRepository.findById(WORKER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> trustScoreService.addTrustScore(WORKER_ID))
                .isInstanceOf(TrustScoreNotFoundException.class);
    }
}
