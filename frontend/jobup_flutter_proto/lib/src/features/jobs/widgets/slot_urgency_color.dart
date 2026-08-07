import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/job.dart';

/// 남은 자리의 급함을 알리는 색.
///
/// 목록 카드와 공고 상세가 같은 값을 써야 한다. 같은 공고인데 목록에서는
/// 빨갛고 상세에서는 검으면, 색이 전하려던 "서두르세요"가 사라진다.
extension JobSlotUrgencyColor on JobSlotUrgency {
  Color get color => switch (this) {
    JobSlotUrgency.none => blue,
    JobSlotUrgency.scarce => const Color(0xFFA53B2A),
    JobSlotUrgency.plenty => const Color(0xFF2E7D32),
  };
}
