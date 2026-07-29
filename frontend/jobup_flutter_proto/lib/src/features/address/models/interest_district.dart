class InterestDistrict {
  const InterestDistrict({
    required this.id,
    required this.sigunguCode,
    required this.sido,
    required this.sigungu,
  });

  final int id;
  final String sigunguCode;
  final String sido;
  final String sigungu;

  String get label => '$sido $sigungu';

  factory InterestDistrict.fromJson(Map<String, Object?> json) {
    return InterestDistrict(
      id: (json['id'] as num).toInt(),
      sigunguCode: json['sigunguCode'] as String? ?? '',
      sido: json['sido'] as String? ?? '',
      sigungu: json['sigungu'] as String? ?? '',
    );
  }
}
