import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_waitlist_preview_repository.dart';
import '../data/waitlist_preview_repository.dart';
import '../models/waitlist_preview.dart';

final waitlistPreviewRepositoryProvider = Provider<WaitlistPreviewRepository>(
  (ref) => MockWaitlistPreviewRepository(),
  name: 'waitlistPreviewRepositoryProvider',
);

final waitlistPreviewProvider =
    AsyncNotifierProvider<WaitlistPreviewController, WaitlistPreview?>(
      WaitlistPreviewController.new,
      name: 'waitlistPreviewProvider',
    );

class WaitlistPreviewController extends AsyncNotifier<WaitlistPreview?> {
  bool _isAccepting = false;

  @override
  Future<WaitlistPreview?> build() {
    final repository = ref.watch(waitlistPreviewRepositoryProvider);
    return repository.getWaitlistPreview();
  }

  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }

  Future<bool> acceptOffer() async {
    final current = state.value;
    if (_isAccepting || current == null || !current.canAccept) return false;

    _isAccepting = true;
    try {
      final repository = ref.read(waitlistPreviewRepositoryProvider);
      await repository.acceptOffer();
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    } finally {
      _isAccepting = false;
    }
  }
}
