import 'package:flutter/foundation.dart';

import '../models/mutual_survey.dart';
import 'mutual_survey_repository.dart';

/// 백엔드 없이 평가 흐름을 확인하기 위한 메모리 저장소.
/// 제출한 (역할, 근무기록) 조합은 대기 목록에서 사라진다.
class MockMutualSurveyRepository implements MutualSurveyRepository {
  MockMutualSurveyRepository({List<PendingSurvey>? seed})
    : _pending = [...(seed ?? _defaultSeed)];

  final List<PendingSurvey> _pending;

  static final _defaultSeed = [
    const PendingSurvey(
      attendanceRecordId: 1,
      jobPostId: 101,
      jobTitle: '편의점 야간 근무',
      role: SurveyRole.worker,
    ),
    const PendingSurvey(
      attendanceRecordId: 2,
      jobPostId: 102,
      jobTitle: '행사 스태프',
      role: SurveyRole.employer,
    ),
  ];

  @override
  Future<List<PendingSurvey>> getPending() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_pending);
  }

  @override
  Future<void> submit({
    required SurveyRole role,
    required int attendanceRecordId,
    required bool skipped,
    Map<String, bool> answers = const {},
  }) async {
    debugPrint(
      '[Survey] 제출: ${role.name} / record $attendanceRecordId / '
      'skipped=$skipped / $answers',
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _pending.removeWhere(
      (item) => item.attendanceRecordId == attendanceRecordId && item.role == role,
    );
  }
}
