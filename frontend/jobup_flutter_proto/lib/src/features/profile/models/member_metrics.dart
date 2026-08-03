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

String _withComma(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (match) => ',',
);
