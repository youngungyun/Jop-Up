import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../data/http_interest_district_repository.dart';
import '../data/interest_district_repository.dart';
import '../data/mock_interest_district_repository.dart';
import '../models/district_option.dart';
import '../models/interest_district.dart';

final currentMemberIdProvider = Provider<int?>(
  (ref) => ref.watch(authSessionProvider.select((session) => session.memberId)),
  name: 'currentMemberIdProvider',
);

final interestDistrictRepositoryProvider = Provider<InterestDistrictRepository>(
  (ref) {
    final config = ref.watch(appConfigProvider);
    if (config.useMockInterestDistricts || config.useMockInterestFeed) {
      return MockInterestDistrictRepository();
    }
    return HttpInterestDistrictRepository(
      apiClient: ref.watch(apiClientProvider),
    );
  },
  name: 'interestDistrictRepositoryProvider',
);

final interestDistrictListProvider =
    FutureProvider.autoDispose<List<InterestDistrict>>((ref) {
      final memberId = ref.watch(currentMemberIdProvider);
      if (memberId == null) {
        throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
      }
      return ref
          .watch(interestDistrictRepositoryProvider)
          .getInterestDistricts(memberId: memberId);
    }, name: 'interestDistrictListProvider');

final interestDistrictActionProvider =
    AsyncNotifierProvider.autoDispose<InterestDistrictActionController, void>(
      InterestDistrictActionController.new,
      name: 'interestDistrictActionProvider',
    );

class InterestDistrictActionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> add(DistrictOption district) async {
    await addAll([district]);
  }

  Future<void> addAll(List<DistrictOption> districts) async {
    if (state.isLoading) return;
    if (districts.isEmpty) return;

    final memberId = ref.read(currentMemberIdProvider);
    if (memberId == null) {
      state = AsyncError(
        StateError('로그인한 회원 정보를 확인할 수 없습니다.'),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(interestDistrictRepositoryProvider);
      for (final district in districts) {
        await repository.addInterestDistrict(
          memberId: memberId,
          district: district,
        );
      }
      ref.invalidate(interestDistrictListProvider);
      await ref.read(interestDistrictListProvider.future);
    });
  }

  Future<void> delete(int id) async {
    if (state.isLoading) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(interestDistrictRepositoryProvider)
          .deleteInterestDistrict(id: id);
      ref.invalidate(interestDistrictListProvider);
      await ref.read(interestDistrictListProvider.future);
    });
  }
}
