import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'models/settlement.dart';
import 'providers/settlement_providers.dart';

/// 정산 내역 화면.
///
/// 시니어 사용자가 주로 쓰는 화면이라 정보를 줄이고 글자를 크게 뒀다:
/// 상단에 "최근 정산 내역 합계" 한 줄, 그 아래로 근무별 내역 카드 목록만
/// 보여준다. 카드를 누르면 그 한 건의 상세 정보를 팝업(바텀시트)으로
/// 보여준다 — 별도 화면으로 이동하지 않는 단순한 조회라서다.
class SettlementHistoryPage extends ConsumerWidget {
  const SettlementHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryState = ref.watch(settlementSummaryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('정산 내역')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(settlementSummaryProvider.notifier).refresh(),
          child: summaryState.when(
            data: (summary) => _SettlementList(summary: summary),
            loading: () => _loadingList(),
            error: (error, stackTrace) => _errorList(
              onRetry: () =>
                  ref.read(settlementSummaryProvider.notifier).retry(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingList() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: const [
      Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      ),
    ],
  );

  Widget _errorList({required VoidCallback onRetry}) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            const Text('정산 내역을 불러오지 못했어요.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      ),
    ],
  );
}

class _SettlementList extends StatelessWidget {
  const _SettlementList({required this.summary});

  final SettlementSummary summary;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: AppSizing.pagePadding,
    children: [
      _SettlementSummaryCard(summary: summary),
      const SizedBox(height: 24),
      const SectionTitle(
        kicker: '근무별 내역',
        title: '눌러서 자세히 볼 수 있어요',
        alignEnd: true,
      ),
      const SizedBox(height: 12),
      if (summary.records.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text(
            '아직 정산 내역이 없어요.',
            textAlign: TextAlign.right,
            style: TextStyle(color: muted),
          ),
        )
      else
        for (final record in summary.records) ...[
          _SettlementRecordCard(
            record: record,
            onTap: () => showSettlementDetailSheet(context, record),
          ),
          const SizedBox(height: 12),
        ],
    ],
  );
}

class _SettlementSummaryCard extends StatelessWidget {
  const _SettlementSummaryCard({required this.summary});

  final SettlementSummary summary;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF303449),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        // 완료 내역 카드를 뺀 나머지 내용은 오른쪽 정렬로 통일한다.
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text(
            '최근 정산 내역 합계',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            summary.totalPaidAmountLabel,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (summary.pendingAmount > 0) ...[
            const SizedBox(height: 14),
            Text(
              '정산 예정 금액 ${summary.pendingAmountLabel}',
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ],
        ],
      ),
    ),
  );
}

class _SettlementRecordCard extends StatelessWidget {
  const _SettlementRecordCard({required this.record, required this.onTap});

  final SettlementRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _SettlementStatusIcon(status: record.status),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.jobTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${record.workDateLabel} · ${record.workHoursLabel}',
                    style: const TextStyle(color: muted, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  record.amountLabel,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                _SettlementStatusChip(status: record.status),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _SettlementStatusIcon extends StatelessWidget {
  const _SettlementStatusIcon({required this.status});

  final SettlementStatus status;

  @override
  Widget build(BuildContext context) {
    final isPaid = status == SettlementStatus.paid;
    return CircleAvatar(
      radius: 22,
      backgroundColor: isPaid ? const Color(0xFFE0EADF) : blueSoft,
      child: Icon(
        isPaid ? Icons.check : Icons.hourglass_top,
        color: isPaid ? const Color(0xFF315D3A) : blue,
      ),
    );
  }
}

class _SettlementStatusChip extends StatelessWidget {
  const _SettlementStatusChip({required this.status});

  final SettlementStatus status;

  @override
  Widget build(BuildContext context) {
    final isPaid = status == SettlementStatus.paid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPaid ? const Color(0xFFE0EADF) : blueSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: isPaid ? const Color(0xFF315D3A) : blue,
        ),
      ),
    );
  }
}

/// 정산 내역 한 건의 상세 정보를 보여주는 팝업(바텀시트).
/// 새 화면으로 이동하지 않고, 확인 후 "닫기" 한 번이면 끝나는 단순한
/// 흐름으로 만들었다.
Future<void> showSettlementDetailSheet(
  BuildContext context,
  SettlementRecord record,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record.jobTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            _SettlementStatusChip(status: record.status),
            const SizedBox(height: 20),
            Text(
              record.amountLabel,
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            InfoRow('근무 날짜', record.workDateLabel),
            InfoRow('근무 시간', record.workHoursLabel),
            InfoRow(
              record.status == SettlementStatus.paid ? '지급일' : '안내',
              record.status == SettlementStatus.paid
                  ? _paidAtLabel(record.paidAt)
                  : '근무가 확인되면 자동으로 정산돼요.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('닫기'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _paidAtLabel(DateTime? paidAt) {
  if (paidAt == null) return '-';
  final period = paidAt.hour < 12 ? '오전' : '오후';
  final hour12 = paidAt.hour % 12 == 0 ? 12 : paidAt.hour % 12;
  final minute = paidAt.minute.toString().padLeft(2, '0');
  return '${paidAt.year}년 ${paidAt.month}월 ${paidAt.day}일 $period $hour12:$minute';
}
