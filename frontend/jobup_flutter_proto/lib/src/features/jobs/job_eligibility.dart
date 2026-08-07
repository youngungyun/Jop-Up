import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../profile/providers/certificate_providers.dart';
import '../profile/providers/member_metrics_providers.dart';
import 'models/job.dart';

/// '일 신청하기' 버튼을 켤 수 있는지 판단한 결과.
///
/// 미충족이면 어떤 조건이 모자란지(자격증·신뢰 점수) 함께 담아 버튼 아래에
/// 이유를 보여줄 수 있게 한다.
class JobEligibility {
  const JobEligibility.eligible()
    : meets = true,
      missingCertifications = const [],
      requiredTrustScore = null,
      currentTrustScore = null;

  const JobEligibility._blocked({
    this.missingCertifications = const [],
    this.requiredTrustScore,
    this.currentTrustScore,
  }) : meets = false;

  /// 신청 자격을 갖췄는지.
  final bool meets;

  /// 보유하지 않아 막힌 자격증 이름들.
  final List<String> missingCertifications;

  /// 신뢰 점수가 모자라 막혔을 때 필요한 하한. 신뢰 점수가 원인이 아니면 null.
  final int? requiredTrustScore;

  /// 현재 내 신뢰 점수(안내 문구용). 아직 모르면 null.
  final int? currentTrustScore;

  /// 버튼 아래에 보여줄 미충족 사유. 충족했으면 null.
  String? get reason {
    if (meets) return null;
    final parts = <String>[];
    if (missingCertifications.isNotEmpty) {
      parts.add('필요한 자격증이 없어요: ${missingCertifications.join(', ')}');
    }
    if (requiredTrustScore != null) {
      final now = currentTrustScore != null ? ' (지금 $currentTrustScore점)' : '';
      parts.add('신뢰 점수가 $requiredTrustScore점 이상이어야 해요$now');
    }
    return parts.isEmpty ? null : parts.join('\n');
  }
}

/// 로그인한 구직자의 자격증·신뢰 점수로 이 공고에 신청할 수 있는지 따진다.
///
/// - 조건이 없는 공고([Job.hasRequirements]가 false)는 구직자 정보를 볼 것 없이
///   항상 신청 가능. (조건 없는 카드는 이 두 Provider를 구독하지도 않는다.)
/// - 아직 내 자격증/신뢰 점수를 불러오는 중이거나 실패했으면 잠그지 않는다.
///   확실히 미충족일 때만 막아, 로딩 첫 프레임에 버튼이 헛되이 꺼지지 않게 한다.
/// - 자격증은 "등록만 되어 있으면 인정"한다(진위 확인 상태와 무관하게 보유로 봄).
JobEligibility evaluateJobEligibility(WidgetRef ref, Job job) {
  if (!job.hasRequirements) return const JobEligibility.eligible();

  final certificates = ref.watch(certificateProvider).value;
  final trust = ref.watch(trustScoreProvider).value;

  final missing = <String>[];
  if (certificates != null && job.requiredCertifications.isNotEmpty) {
    final heldIds = certificates.map((certificate) => certificate.id).toSet();
    for (final required in job.requiredCertifications) {
      if (!heldIds.contains(required.id)) missing.add(required.name);
    }
  }

  int? requiredTrust;
  if (trust != null &&
      job.minTrustScore != null &&
      trust.value < job.minTrustScore!) {
    requiredTrust = job.minTrustScore;
  }

  if (missing.isEmpty && requiredTrust == null) {
    return const JobEligibility.eligible();
  }
  return JobEligibility._blocked(
    missingCertifications: missing,
    requiredTrustScore: requiredTrust,
    currentTrustScore: trust?.value,
  );
}
