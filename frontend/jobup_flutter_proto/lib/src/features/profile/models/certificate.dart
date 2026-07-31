/// 자격증 진위 확인 상태. 백엔드 `VerifyStatus`와 값을 맞춘다.
/// 진위 검증은 명세(F03)상 mock 처리이므로 화면에서는 안내 표시로만 쓴다.
enum CertificateVerifyStatus {
  pending,
  verified,
  rejected;

  static CertificateVerifyStatus fromName(String? name) => switch (name) {
    'VERIFIED' => CertificateVerifyStatus.verified,
    'REJECTED' => CertificateVerifyStatus.rejected,
    _ => CertificateVerifyStatus.pending,
  };

  String get label => switch (this) {
    CertificateVerifyStatus.verified => '확인 완료',
    CertificateVerifyStatus.rejected => '확인 실패',
    CertificateVerifyStatus.pending => '확인 중',
  };
}

/// 내가 등록한 자격증 한 건. 백엔드 `CertificationResponse`와 필드를 맞춘다.
class Certificate {
  const Certificate({
    required this.id,
    required this.name,
    this.verifyStatus = CertificateVerifyStatus.pending,
  });

  factory Certificate.fromJson(Map<String, Object?> json) => Certificate(
    id: (json['certificationId'] as num).toInt(),
    name: json['name'] as String? ?? '',
    verifyStatus: CertificateVerifyStatus.fromName(
      json['verifyStatus'] as String?,
    ),
  );

  final int id;
  final String name;
  final CertificateVerifyStatus verifyStatus;
}

/// 등록할 때 고르는 자격증 카탈로그 항목. 백엔드 `CertificationCatalogResponse`.
class CertificateCatalogItem {
  const CertificateCatalogItem({required this.id, required this.name});

  factory CertificateCatalogItem.fromJson(Map<String, Object?> json) =>
      CertificateCatalogItem(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
      );

  final int id;
  final String name;
}
