import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/employer_review_repository.dart';
import '../data/http_employer_review_repository.dart';
import '../models/employer_review_summary.dart';

final employerReviewRepositoryProvider = Provider<EmployerReviewRepository>(
  (ref) =>
      HttpEmployerReviewRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'employerReviewRepositoryProvider',
);

final employerReviewSummaryProvider = FutureProvider.autoDispose
    .family<EmployerReviewSummary, int>(
      (ref, employerId) =>
          ref.watch(employerReviewRepositoryProvider).getSummary(employerId),
      name: 'employerReviewSummaryProvider',
    );
