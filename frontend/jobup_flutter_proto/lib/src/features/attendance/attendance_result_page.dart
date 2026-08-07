import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'models/attendance.dart';

class AttendanceResultPage extends StatelessWidget {
  const AttendanceResultPage({
    super.key,
    required this.scheduleId,
    required this.scheduleTitle,
    required this.stage,
    required this.outcome,
    this.workTimeLabel,
    this.payLabel,
  });

  final String scheduleId;
  final String scheduleTitle;
  final AttendanceStage stage;
  final AttendanceScanOutcome outcome;

  /// 근무 시간 문구(예: "오전 9:00~오후 1:00 · 4시간"). 퇴근 완료 영수증에 쓴다.
  final String? workTimeLabel;

  /// 총 지급액 문구(예: "48,000원"). 퇴근 완료 영수증에 쓴다.
  final String? payLabel;

  @override
  Widget build(BuildContext context) {
    final content = _contentFor(stage, outcome);
    // 퇴근이 완료되면 안내 문구 대신 '한 일·시간·총 지급액' 영수증을 보여준다.
    final showReceipt = content.isSuccess &&
        stage == AttendanceStage.checkOut &&
        payLabel != null;

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: !content.isSuccess),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              if (showReceipt) ...[
                // 완료 문구를 위로 올린다. Spacer로 가운데 띄우지 않고 상단에 붙인다.
                const SizedBox(height: 24),
                _resultAvatar(isSuccess: true),
                const SizedBox(height: 20),
                Text(
                  content.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                _CheckOutReceipt(
                  jobTitle: scheduleTitle,
                  workTimeLabel: workTimeLabel,
                  payLabel: payLabel!,
                ),
                const Spacer(),
              ] else ...[
                const Spacer(),
                _resultAvatar(isSuccess: content.isSuccess),
                const SizedBox(height: 20),
                Text(
                  content.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  content.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, height: 1.5),
                ),
                const SizedBox(height: 8),
                Text(
                  scheduleTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
              ],
              FilledButton(
                onPressed: () => content.isSuccess
                    ? Navigator.of(context).popUntil((route) => route.isFirst)
                    : Navigator.of(context).pop(),
                child: Text(content.isSuccess ? '일정으로 돌아가기' : '다시 스캔하기'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultAvatar({required bool isSuccess}) => CircleAvatar(
    radius: 42,
    backgroundColor: isSuccess ? blue : const Color(0xFFF1F3F5),
    child: Icon(
      isSuccess ? Icons.check : Icons.error_outline,
      size: 44,
      color: isSuccess ? Colors.white : const Color(0xFFBA1A1A),
    ),
  );
}

/// 퇴근 완료 영수증. '한 일 · 시간 · 총 지급액'을 한 장에 보여준다.
class _CheckOutReceipt extends StatelessWidget {
  const _CheckOutReceipt({
    required this.jobTitle,
    required this.workTimeLabel,
    required this.payLabel,
  });

  final String jobTitle;
  final String? workTimeLabel;
  final String payLabel;

  @override
  Widget build(BuildContext context) {
    final hasTime = workTimeLabel != null && workTimeLabel!.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _row('한 일', jobTitle),
            const Divider(height: 24),
            if (hasTime) ...[
              _row('시간', workTimeLabel!),
              const Divider(height: 24),
            ],
            _row('총 지급액', payLabel, emphasize: true),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool emphasize = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: muted,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            color: emphasize ? blue : ink,
            fontSize: emphasize ? 24 : 16,
            fontWeight: emphasize ? FontWeight.w900 : FontWeight.w700,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}

class _ResultContent {
  const _ResultContent({
    required this.isSuccess,
    required this.title,
    required this.description,
  });

  final bool isSuccess;
  final String title;
  final String description;
}

_ResultContent _contentFor(AttendanceStage stage, AttendanceScanOutcome outcome) =>
    switch (outcome) {
      AttendanceScanOutcome.success => _ResultContent(
        isSuccess: true,
        title: '${stage.label}이 확인됐어요!',
        description: stage == AttendanceStage.checkIn
            ? '오늘 근무 잘 부탁드려요.'
            : '오늘도 수고하셨어요. 정산 결과는 곧 확인할 수 있어요.',
      ),
      AttendanceScanOutcome.expiredQr => const _ResultContent(
        isSuccess: false,
        title: 'QR이 만료됐어요',
        description: '화면을 새로고침한 뒤 다시 스캔해 주세요.',
      ),
      AttendanceScanOutcome.wrongPosting => const _ResultContent(
        isSuccess: false,
        title: '다른 공고의 QR이에요',
        description: '오늘 근무와 다른 공고의 QR을 스캔했어요. 현장의 QR을 다시 확인해 주세요.',
      ),
      AttendanceScanOutcome.invalidFormat => const _ResultContent(
        isSuccess: false,
        title: '인식할 수 없는 QR이에요',
        description: 'QR이 손상되었거나 잡업에서 발급한 QR이 아니에요. 다시 스캔해 주세요.',
      ),
      AttendanceScanOutcome.duplicate => const _ResultContent(
        isSuccess: false,
        title: '이미 인증된 근무예요',
        description: '같은 근무에 대해 중복으로 인증할 수 없어요.',
      ),
      AttendanceScanOutcome.serverError => const _ResultContent(
        isSuccess: false,
        title: '잠시 후 다시 시도해 주세요',
        description: '서버에 연결하지 못했어요. 네트워크 상태를 확인한 뒤 다시 스캔해 주세요.',
      ),
    };
