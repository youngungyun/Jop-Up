/// 업종 경력 한 건. 백엔드 `ExperienceResponse`와 필드를 맞춘다.
class WorkExperience {
  const WorkExperience({
    required this.id,
    required this.details,
    required this.workMonth,
  });

  factory WorkExperience.fromJson(Map<String, Object?> json) => WorkExperience(
    id: (json['experienceId'] as num).toInt(),
    details: json['details'] as String? ?? '',
    workMonth: (json['workMonth'] as num?)?.toInt() ?? 0,
  );

  final int id;

  /// 어떤 일을 했는지(예: 마트 진열).
  final String details;

  /// 그 일을 한 총 개월 수. 서버가 개월 단위 정수로 관리한다.
  final int workMonth;

  /// "3년 2개월"처럼 사람이 읽기 쉬운 기간 표기.
  String get periodLabel {
    if (workMonth <= 0) return '기간 미입력';

    final years = workMonth ~/ 12;
    final months = workMonth % 12;
    if (years == 0) return '$months개월';
    if (months == 0) return '$years년';
    return '$years년 $months개월';
  }
}
