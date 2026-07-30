package com.ssafy.jobup.domain.interestdistrict.service;

import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictCreateRequest;
import com.ssafy.jobup.domain.interestdistrict.dto.InterestDistrictResponse;
import com.ssafy.jobup.domain.interestdistrict.entity.InterestDistrict;
import com.ssafy.jobup.domain.interestdistrict.repository.InterestDistrictRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class InterestDistrictService {

    private final InterestDistrictRepository interestDistrictRepository;

    /** 공고 피드(F08)용 — 회원의 관심 시군구 코드만 뽑아준다. 다른 도메인은 이걸 통해서만 접근. */
    @Transactional(readOnly = true)
    public List<String> getSigunguCodes(Long memberId) {
        return interestDistrictRepository.findAllByMemberId(memberId).stream()
                .map(InterestDistrict::getSigunguCode)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<InterestDistrictResponse> getAll(Long memberId) {
        return interestDistrictRepository.findAllByMemberId(memberId).stream()
                .map(InterestDistrictResponse::from)
                .toList();
    }

    /**
     * 관심구역 등록. 이미 등록된 (회원, 시군구)면 실패가 아니라 그 행을 그대로 돌려준다(멱등)
     * — 버튼 연타·응답 유실 후 재요청에도 사용자에게는 항상 "등록됨"으로 보이게.
     */
    /**
     * 주의: 의도적으로 @Transactional을 붙이지 않았다. 하나의 트랜잭션으로 묶으면
     * UNIQUE 위반 예외 시점에 트랜잭션 전체가 롤백 예정으로 표시돼, catch 후의
     * 재조회-성공 응답이 커밋 단계에서 뒤집힌다. 각 리포지토리 호출이 저마다의
     * 짧은 트랜잭션으로 돌게 두면 문제가 없다(단일 INSERT라 묶어서 지킬 원자성도 없음).
     */
    public InterestDistrictResponse register(InterestDistrictCreateRequest request) {
        return interestDistrictRepository
                .findByMemberIdAndSigunguCode(request.memberId(), request.sigunguCode())
                .map(InterestDistrictResponse::from)
                .orElseGet(() -> saveNew(request));
    }

    private InterestDistrictResponse saveNew(InterestDistrictCreateRequest request) {
        try {
            return InterestDistrictResponse.from(
                    interestDistrictRepository.save(InterestDistrict.builder()
                            .memberId(request.memberId())
                            .sigunguCode(request.sigunguCode())
                            .sido(request.sido())
                            .sigungu(request.sigungu())
                            .build()));
        } catch (DataIntegrityViolationException e) {
            // 동시 요청이 먼저 저장한 경우(UNIQUE 위반). 이미 등록돼 있으니 실패가 아니라
            // 그 행을 되찾아 성공으로 응답한다 — 위 조회와 합쳐 어떤 타이밍에도 멱등.
            return interestDistrictRepository
                    .findByMemberIdAndSigunguCode(request.memberId(), request.sigunguCode())
                    .map(InterestDistrictResponse::from)
                    .orElseThrow(() -> e);
        }
    }

    /** 관심구역 삭제. 이미 없는 id면 조용히 성공 처리(멱등) — 삭제 재시도가 에러로 보이지 않게. */
    @Transactional
    public void remove(Long id) {
        interestDistrictRepository.deleteById(id);
    }
}
