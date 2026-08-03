package com.ssafy.jobup.domain.settlement.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.settlement.dto.response.SettlementResponse;
import com.ssafy.jobup.domain.settlement.entity.Settlement;
import com.ssafy.jobup.domain.settlement.repository.SettlementRepository;
import com.ssafy.jobup.domain.wallet.exception.WalletNotFoundException;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.util.List;

@Service
@RequiredArgsConstructor
public class SettlementService {

    private final SettlementRepository settlementRepository;
    private final WalletService walletService;
    private final Clock clock;

    /**
     * 정산 처리 진행
     * @param record
     * @return 정산 처리 진행 여부(중복 퇴근 체크시 false 리턴)
     */
    @Transactional
    public boolean settle(AttendanceRecord record) throws
            WalletNotFoundException {
        var recordId = record.getId();
        // 이미 정산되었으면 즉시 리턴
        if (settlementRepository.existsByAttendanceRecordId(recordId)) {
            return false;
        }

        var jobPost = record.getJobPost();
        var worker = record.getWorker();
        long amount = record.getJobPost().getPay();

        var settlement = Settlement.builder()
                .amount(amount)
                .jobPost(jobPost)
                .worker(worker)
                .attendanceRecord(record)
                .settledAt(clock.instant())
                .build();
        settlementRepository.save(settlement);

        walletService.addBalance(worker.getId(), amount);

        return true;
    }

    /**
     * 최대 최근 20개의 정산만 보여줌
     * @param workerId
     * @return
     */
    @Transactional(readOnly = true)
    public List<SettlementResponse> getMySettlements(Long workerId) {
        return settlementRepository.findTop20ByWorkerIdOrderBySettledAtDesc(workerId)
                .stream()
                .map((settlement) -> new SettlementResponse(
                        settlement.getJobPost().getTitle(),
                        settlement.getJobPost().getWorkStartAt().toLocalDate(),
                        settlement.getAmount()
                ))
                .toList();

    }
}
