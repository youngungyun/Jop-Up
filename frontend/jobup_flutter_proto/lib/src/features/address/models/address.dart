class AddressSuggestion {
  const AddressSuggestion({
    required this.roadAddress,
    required this.jibunAddress,
    required this.zipCode,
    required this.bcode,
    required this.sigunguCode,
    required this.sido,
    required this.sigungu,
  });

  final String roadAddress;
  final String jibunAddress;
  final String zipCode;
  final String bcode;
  final String sigunguCode;
  final String sido;
  final String sigungu;

  factory AddressSuggestion.fromJson(Map<String, Object?> json) =>
      AddressSuggestion(
        roadAddress: json['roadAddress'] as String? ?? '',
        jibunAddress: json['jibunAddress'] as String? ?? '',
        zipCode: json['zipCode'] as String? ?? '',
        bcode: json['bcode'] as String? ?? '',
        sigunguCode: json['sigunguCode'] as String? ?? '',
        sido: json['sido'] as String? ?? '',
        sigungu: json['sigungu'] as String? ?? '',
      );
}

