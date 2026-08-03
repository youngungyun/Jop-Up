import 'package:flutter_riverpod/flutter_riverpod.dart';

final activeJobApplicationsProvider =
    NotifierProvider<ActiveJobApplicationsController, Map<String, String>>(
      ActiveJobApplicationsController.new,
      name: 'activeJobApplicationsProvider',
    );

class ActiveJobApplicationsController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void record({required String jobId, required String applicationId}) {
    state = {...state, jobId: applicationId};
  }

  void removeByApplicationId(String applicationId) {
    state = Map.unmodifiable(
      Map.of(state)..removeWhere((_, value) => value == applicationId),
    );
  }
}
