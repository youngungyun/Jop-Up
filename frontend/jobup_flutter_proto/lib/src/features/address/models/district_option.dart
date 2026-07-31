class DistrictOption {
  const DistrictOption({
    required this.sigunguCode,
    required this.sido,
    required this.sigungu,
  });

  final String sigunguCode;
  final String sido;
  final String sigungu;

  String get label => '$sido $sigungu';

  factory DistrictOption.fromJson(Map<String, Object?> json) => DistrictOption(
    sigunguCode: json['sigunguCode'] as String? ?? '',
    sido: json['sido'] as String? ?? '',
    sigungu: json['sigungu'] as String? ?? '',
  );
}
