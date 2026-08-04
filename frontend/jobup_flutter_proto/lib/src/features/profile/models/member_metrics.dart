class TrustScoreMetric {
  const TrustScoreMetric(this.value);

  final int value;

  double get progress => (value.clamp(0, 100)) / 100;

  String get label => '$value점';
}

class WalletBalanceMetric {
  const WalletBalanceMetric(this.value);

  final int value;

  String get label => '${_withComma(value)}원';
}

/// 근무 횟수 요약. 서버가 원시 횟수만 주고 비율은 여기서 만든다.
class WorkCountSummaryMetric {
  const WorkCountSummaryMetric({
    required this.workCount,
    required this.completedWorkCount,
  });

  /// 노쇼를 포함한 총 근무 횟수.
  final int workCount;

  /// 정상 완료한 근무 횟수.
  final int completedWorkCount;

  String get workCountLabel => '$workCount번';

  /// 근무 이력이 없으면 0%가 아니라 '-'로 둔다. 한 번도 일하지 않은 사람을
  /// 완료율 0%로 표시하면 약속을 어긴 것처럼 읽힌다.
  String get completionRateLabel {
    if (workCount <= 0) return '-';
    return '${(completedWorkCount * 100 / workCount).round()}%';
  }
}

String _withComma(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (match) => ',',
);
