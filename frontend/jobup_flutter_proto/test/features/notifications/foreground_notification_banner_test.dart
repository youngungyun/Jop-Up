@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/notifications/foreground_notification_banner_test.dart --run-skipped')
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_frame.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/waitlist_preview_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';
import 'package:jobup_flutter_proto/src/features/notifications/models/app_notification.dart';
import 'package:jobup_flutter_proto/src/features/notifications/providers/notification_providers.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  testWidgets('내 일정 화면에서 새 알림을 받으면 인앱 배너를 표시한다', (tester) async {
    final waitlistRepository = _OfferedWaitlistRepository();
    await pumpDebugApp(tester, waitlistRepository: waitlistRepository);

    final context = tester.element(find.byType(AppFrame));
    final container = ProviderScope.containerOf(context);
    container.read(notificationArrivalHandlerProvider)(
      AppNotification(
        id: 999,
        type: AppNotificationType.successionOffer,
        title: '신청 가능해요',
        body: '‘물류센터 분류’ 근무 승계 제안이 도착했어요.',
        jobPostId: 10,
        createdAt: DateTime(2026, 8, 2),
        isRead: false,
      ),
    );
    await tester.pump();

    expect(find.text('새 알림'), findsOneWidget);
    expect(find.text('신청 가능해요'), findsOneWidget);
    expect(find.text('공고 · 물류센터 분류'), findsOneWidget);
    expect(find.text('거절하기'), findsOneWidget);
    expect(find.text('신청하기'), findsOneWidget);

    await tester.tap(find.text('신청하기'));
    await tester.pumpAndSettle();

    expect(waitlistRepository.acceptedId, 'application-10');
    expect(find.text('새 알림'), findsNothing);
    expect(find.text('신청이 완료됐어요. 내 일정에서 확인해 주세요.'), findsOneWidget);
  });

  testWidgets('알림 탭 진입 후 새로 도착한 알림만 미읽음으로 표시한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '알림');

    expect(find.text('새 알림이 없어요.'), findsOneWidget);

    final context = tester.element(find.byType(AppFrame));
    final container = ProviderScope.containerOf(context);
    container.read(notificationArrivalHandlerProvider)(
      AppNotification(
        id: 1000,
        type: AppNotificationType.jobPostCanceled,
        title: '공고가 취소되었어요',
        body: '신청하신 근무가 취소되었습니다.',
        jobPostId: 11,
        createdAt: DateTime(2026, 8, 3),
        isRead: false,
      ),
    );
    await tester.pump();

    expect(find.text('새 알림 1개가 있어요.'), findsOneWidget);
    expect(find.text('새 알림'), findsOneWidget);
  });
}

class _OfferedWaitlistRepository implements WaitlistPreviewRepository {
  String? acceptedId;
  String? rejectedId;

  @override
  Future<List<WaitlistPreview>> getWaitlistPreviews() async => [
    WaitlistPreview(
      id: 'application-10',
      jobPostId: '10',
      jobTitle: '물류센터 분류',
      position: 4,
      recruitCount: 3,
      status: WaitlistPreviewStatus.offerAvailable,
      offerExpiresAt: DateTime.now().add(const Duration(minutes: 10)),
    ),
  ];

  @override
  Future<void> acceptOffer(String id) async {
    acceptedId = id;
  }

  @override
  Future<void> rejectOffer(String id) async {
    rejectedId = id;
  }
}
