package com.ssafy.jobup.domain.trust.service;

import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.trust.TrustPolicy;
import com.ssafy.jobup.domain.trust.dto.response.TrustScoreResponse;
import com.ssafy.jobup.domain.trust.entity.TrustScore;
import com.ssafy.jobup.domain.trust.exception.TrustScoreNotFoundException;
import com.ssafy.jobup.domain.trust.repository.TrustScoreRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import static com.ssafy.jobup.domain.trust.TrustPolicy.ADD_TRUST_SCORE;

@Service
@RequiredArgsConstructor
public class TrustScoreService {

    private final TrustScoreRepository trustScoreRepository;

    /**
     * 멤버 생성과 함께 신뢰 점수 레코드 생성
     * @param worker
     * @return
     */
    @Transactional
    public TrustScore createScore(Member worker) {
        TrustScore trustScore = TrustScore.builder()
                .worker(worker)
                .initialScore(TrustPolicy.INITIAL_TRUST_SCORE)
                .build();

        return trustScoreRepository.save(trustScore);
    }

    /**
     * 근로자가 자신의 신뢰 점수 조회
     * @param workerId
     * @return
     */
    @Transactional(readOnly = true)
    public TrustScoreResponse getMyTrustScore(Long workerId) {
        var trustScore = trustScoreRepository.findById(workerId)
                .orElseThrow(() -> new TrustScoreNotFoundException(workerId));
        return new TrustScoreResponse(trustScore.getScore());
    }

    /**
     * 정상 퇴근시 신뢰 점수 상승
     * @param workerId
     */
    @Transactional
    public void addTrustScore(Long workerId) {
        var trustScore = trustScoreRepository.findById(workerId)
                .orElseThrow(() -> new TrustScoreNotFoundException(workerId));
        trustScore.add(ADD_TRUST_SCORE);
    }
}
