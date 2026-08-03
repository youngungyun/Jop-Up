package com.ssafy.jobup.domain.settlement.service;

import com.ssafy.jobup.domain.attendance.record.entity.AttendanceRecord;
import com.ssafy.jobup.domain.attendance.support.AttendanceFixtures;
import com.ssafy.jobup.domain.jobpost.entity.JobPost;
import com.ssafy.jobup.domain.member.entity.Member;
import com.ssafy.jobup.domain.settlement.dto.response.SettlementResponse;
import com.ssafy.jobup.domain.settlement.entity.Settlement;
import com.ssafy.jobup.domain.settlement.repository.SettlementRepository;
import com.ssafy.jobup.domain.settlement.support.SettlementFixtures;
import com.ssafy.jobup.domain.wallet.exception.WalletNotFoundException;
import com.ssafy.jobup.domain.wallet.service.WalletService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.willThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class SettlementServiceTest {

    private static final Long RECORD_ID = 1L;
    private static final Long JOB_POST_ID = 1L;
    private static final Long EMPLOYER_ID = 10L;
    private static final Long WORKER_ID = 100L;
    private static final Long PAY = 100_000L;
    private static final Instant NOW = Instant.parse("2026-08-10T09:30:00Z");

    @Mock
    private SettlementRepository settlementRepository;

    @Mock
    private WalletService walletService;

    private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);

    private SettlementService service() {
        return new SettlementService(settlementRepository, walletService, clock);
    }

    // ----- settle() -----

    @Test
    @DisplayName("settle - 지급액은 공고 명시 금액(job_post.pay)이고 정산 시각은 Clock에서 얻는다")
    void settle_notSettledYet_savesSettlementWithJobPostPay() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        service().settle(record);

        ArgumentCaptor<Settlement> captor = ArgumentCaptor.forClass(Settlement.class);
        verify(settlementRepository).save(captor.capture());
        Settlement saved = captor.getValue();
        assertThat(saved.getAmount()).isEqualTo(PAY);
        assertThat(saved.getSettledAt()).isEqualTo(NOW);
        assertThat(saved.getAttendanceRecord()).isSameAs(record);
        assertThat(saved.getWorker().getId()).isEqualTo(WORKER_ID);
        assertThat(saved.getJobPost().getId()).isEqualTo(JOB_POST_ID);
    }

    @Test
    @DisplayName("settle - 정산 금액만큼 근로자 지갑 잔액을 올린다")
    void settle_notSettledYet_addsBalanceToWorkerWallet() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        service().settle(record);

        verify(walletService).addBalance(WORKER_ID, PAY);
    }

    @Test
    @DisplayName("settle - 이미 정산된 기록이면 정산 저장도 잔액 증가도 하지 않는다 (재스캔 이중 지급 방지)")
    void settle_alreadySettled_doesNotSaveOrAddBalance() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(true);

        service().settle(record);

        verify(settlementRepository, never()).save(any());
        verify(walletService, never()).addBalance(any(), any());
    }

    @Test
    @DisplayName("settle - 이번에 정산했으면 true를 반환한다 (호출자의 신뢰 점수 상승 조건)")
    void settle_notSettledYet_returnsTrue() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);

        assertThat(service().settle(record)).isTrue();
    }

    @Test
    @DisplayName("settle - 이미 정산된 기록이면 false를 반환한다 (재스캔 시 신뢰 점수 중복 상승 방지)")
    void settle_alreadySettled_returnsFalse() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(true);

        assertThat(service().settle(record)).isFalse();
    }

    @Test
    @DisplayName("settle - 지갑이 없어 잔액 갱신에 실패하면 예외를 전파해 정산 저장까지 롤백시킨다")
    void settle_walletMissing_propagatesWalletNotFoundException() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.existsByAttendanceRecordId(RECORD_ID)).willReturn(false);
        willThrow(new WalletNotFoundException(WORKER_ID))
                .given(walletService).addBalance(WORKER_ID, PAY);

        SettlementService service = service();
        assertThatThrownBy(() -> service.settle(record))
                .isInstanceOf(WalletNotFoundException.class);
    }

    // ----- getMySettlements() -----

    @Test
    @DisplayName("getMySettlements - 공고 제목·근무일·지급액으로 변환해 반환한다")
    void getMySettlements_mapsJobPostTitleAndWorkDate() {
        AttendanceRecord record = completedRecord();
        given(settlementRepository.findTop20ByWorkerIdOrderBySettledAtDesc(WORKER_ID))
                .willReturn(List.of(SettlementFixtures.settlement(1L, record, NOW)));

        List<SettlementResponse> responses = service().getMySettlements(WORKER_ID);

        assertThat(responses)
                .extracting(SettlementResponse::jobTitle,
                        SettlementResponse::workDate,
                        SettlementResponse::amount)
                .containsExactly(tuple("행사 스태프 모집", LocalDate.of(2026, 8, 10), PAY));
    }

    @Test
    @DisplayName("getMySettlements - 정산 내역이 없으면 빈 목록을 반환한다")
    void getMySettlements_noSettlements_returnsEmptyList() {
        given(settlementRepository.findTop20ByWorkerIdOrderBySettledAtDesc(WORKER_ID))
                .willReturn(List.of());

        assertThat(service().getMySettlements(WORKER_ID)).isEmpty();
    }

    private AttendanceRecord completedRecord() {
        JobPost jobPost = AttendanceFixtures.jobPost(JOB_POST_ID, EMPLOYER_ID);
        Member worker = AttendanceFixtures.member(WORKER_ID);
        AttendanceRecord record = AttendanceFixtures.attendanceRecord(RECORD_ID, jobPost, worker);
        record.checkIn(NOW.minusSeconds(3600));
        record.checkOut(NOW);
        return record;
    }
}
