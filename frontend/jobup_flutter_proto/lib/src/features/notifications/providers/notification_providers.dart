import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../app/app_tab_controller.dart';
import '../../../shared/server_time.dart';
import '../../jobs/providers/waitlist_preview_providers.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../survey/providers/mutual_survey_providers.dart';
import '../data/notification_device_service.dart';
import '../data/notification_repository.dart';
import '../data/notification_sse_client.dart';
import '../models/app_notification.dart';

final firebaseMessagingAvailableProvider = Provider<bool>(
  (ref) => false,
  name: 'firebaseMessagingAvailableProvider',
);

final notificationsEnabledProvider = Provider<bool>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) return false;
  return config.enableNotifications ||
      ref.watch(firebaseMessagingAvailableProvider);
}, name: 'notificationsEnabledProvider');

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (!ref.watch(notificationsEnabledProvider)) {
    return MockNotificationRepository();
  }
  return HttpNotificationRepository(ref.watch(apiClientProvider));
}, name: 'notificationRepositoryProvider');

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, NotificationInbox>(
      NotificationsController.new,
      name: 'notificationsProvider',
    );

final foregroundNotificationProvider =
    NotifierProvider<ForegroundNotificationController, AppNotification?>(
      ForegroundNotificationController.new,
      name: 'foregroundNotificationProvider',
    );

final successionOfferActionProvider =
    NotifierProvider<SuccessionOfferActionController, Set<int>>(
      SuccessionOfferActionController.new,
      name: 'successionOfferActionProvider',
    );

class SuccessionOfferActionController extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  Future<bool> accept(AppNotification notification) =>
      _respond(notification, acceptOffer: true);

  Future<bool> reject(AppNotification notification) =>
      _respond(notification, acceptOffer: false);

  Future<bool> _respond(
    AppNotification notification, {
    required bool acceptOffer,
  }) async {
    final jobPostId = notification.jobPostId;
    if (notification.type != AppNotificationType.successionOffer ||
        notification.isExpired ||
        jobPostId == null ||
        state.contains(notification.id)) {
      return false;
    }

    state = {...state, notification.id};
    try {
      await ref.read(waitlistPreviewsProvider.notifier).refresh();
      final previews = ref.read(waitlistPreviewsProvider).value ?? const [];
      final offer = previews
          .where(
            (preview) => preview.jobPostId == '$jobPostId' && preview.canAccept,
          )
          .firstOrNull;
      if (offer == null) return false;

      final controller = ref.read(waitlistPreviewsProvider.notifier);
      final completed = acceptOffer
          ? await controller.acceptOffer(offer.id)
          : await controller.rejectOffer(offer.id);
      if (!completed) return false;

      if (acceptOffer) ref.invalidate(confirmedSchedulesProvider);
      try {
        await ref
            .read(notificationsProvider.notifier)
            .markRead(notification.id);
      } catch (_) {
        // 수락 성공은 유지하고 읽음 처리는 알림 탭에서 다시 시도한다.
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      state = {...state}..remove(notification.id);
    }
  }
}

class ForegroundNotificationController extends Notifier<AppNotification?> {
  Timer? _dismissTimer;
  int? _lastNotificationId;
  DateTime? _lastPresentedAt;

  @override
  AppNotification? build() {
    ref.onDispose(() => _dismissTimer?.cancel());
    return null;
  }

  void show(AppNotification notification) {
    final now = DateTime.now();
    final isDuplicate =
        _lastNotificationId == notification.id &&
        _lastPresentedAt != null &&
        now.difference(_lastPresentedAt!) < const Duration(seconds: 10);
    if (isDuplicate) return;

    _lastNotificationId = notification.id;
    _lastPresentedAt = now;
    _dismissTimer?.cancel();
    state = notification;
    _dismissTimer = Timer(const Duration(seconds: 8), dismiss);
  }

  void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    state = null;
  }
}

class NotificationsController extends AsyncNotifier<NotificationInbox> {
  final Set<int> _dismissedNotificationIds = {};

  @override
  Future<NotificationInbox> build() async {
    final inbox = await ref
        .watch(notificationRepositoryProvider)
        .getNotifications();
    return _withoutDismissed(inbox);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () async => _withoutDismissed(
        await ref.read(notificationRepositoryProvider).getNotifications(),
      ),
    );
  }

  void receive(AppNotification notification) {
    if (_dismissedNotificationIds.contains(notification.id)) return;
    state = state.whenData((inbox) {
      final previous = inbox.notifications
          .where((item) => item.id == notification.id)
          .firstOrNull;
      final withoutDuplicate = inbox.notifications
          .where((item) => item.id != notification.id)
          .toList();
      final addsUnread =
          !notification.isRead && (previous == null || previous.isRead);
      return NotificationInbox(
        notifications: [notification, ...withoutDuplicate],
        unreadCount: addsUnread ? inbox.unreadCount + 1 : inbox.unreadCount,
      );
    });
  }

  void dismiss(int notificationId) {
    _dismissedNotificationIds.add(notificationId);
    var shouldMarkRead = false;
    state = state.whenData((inbox) {
      shouldMarkRead = inbox.notifications.any(
        (item) => item.id == notificationId && !item.isRead,
      );
      return NotificationInbox(
        notifications: inbox.notifications
            .where((item) => item.id != notificationId)
            .toList(),
        unreadCount: shouldMarkRead
            ? (inbox.unreadCount - 1).clamp(0, inbox.unreadCount)
            : inbox.unreadCount,
      );
    });
    if (shouldMarkRead) {
      unawaited(
        ref
            .read(notificationRepositoryProvider)
            .markRead(notificationId)
            .catchError((_) {}),
      );
    }
  }

  Future<void> markRead(int notificationId) async {
    await ref.read(notificationRepositoryProvider).markRead(notificationId);
    state = state.whenData((inbox) {
      final wasUnread = inbox.notifications.any(
        (item) => item.id == notificationId && !item.isRead,
      );
      return NotificationInbox(
        notifications: inbox.notifications
            .map(
              (item) => item.id == notificationId
                  ? item.copyWith(isRead: true)
                  : item,
            )
            .toList(),
        unreadCount: wasUnread
            ? (inbox.unreadCount - 1).clamp(0, inbox.unreadCount)
            : inbox.unreadCount,
      );
    });
  }

  Future<void> markAllRead() async {
    await ref.read(notificationRepositoryProvider).markAllRead();
    state = state.whenData(
      (inbox) => NotificationInbox(
        notifications: inbox.notifications
            .map((item) => item.copyWith(isRead: true))
            .toList(),
        unreadCount: 0,
      ),
    );
  }

  NotificationInbox _withoutDismissed(NotificationInbox inbox) {
    final visibleNotifications = inbox.notifications
        .where((item) => !_dismissedNotificationIds.contains(item.id))
        .toList();
    return NotificationInbox(
      notifications: visibleNotifications,
      unreadCount: visibleNotifications.where((item) => !item.isRead).length,
    );
  }
}

final notificationDeviceServiceProvider = Provider<NotificationDeviceService>((
  ref,
) {
  final firebaseAvailable = ref.watch(firebaseMessagingAvailableProvider);
  return NotificationDeviceService(
    ref.watch(apiClientProvider),
    firebaseAvailable ? FirebaseMessaging.instance : null,
  );
}, name: 'notificationDeviceServiceProvider');

final notificationSseClientProvider = Provider<NotificationSseClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final storage = ref.watch(authTokenStorageProvider);
  final client = NotificationSseClient(
    baseUri: config.apiBaseUri,
    accessTokenProvider: storage.readAccessToken,
  );
  ref.onDispose(client.stop);
  return client;
}, name: 'notificationSseClientProvider');

final notificationArrivalHandlerProvider = Provider<NotificationEventHandler>((
  ref,
) {
  // [FE 연동 가이드]
  // SSE와 포그라운드 FCM이 공통으로 진입하는 지점이다. 새 알림 UI나 진동,
  // 소리 정책을 바꿀 때는 채널별 코드를 수정하지 말고 이 핸들러에서 처리한다.
  // 같은 notificationId는 ForegroundNotificationController가 짧은 시간 동안
  // 중복 표시하지 않도록 방어한다.
  return (notification) {
    ref.read(notificationsProvider.notifier).receive(notification);
    ref.read(foregroundNotificationProvider.notifier).show(notification);
    // 알림은 서버발 데이터 변경의 신호이기도 하다 — 영향받는 화면 캐시를 무효화해
    // 새로고침 없이 최신 상태가 보이게 한다. (SSE는 유실될 수 있으므로 가속 장치일 뿐,
    // 화면 진입 시 재조회가 정확성의 최후 보루라는 전제는 유지)
    switch (notification.type) {
      case AppNotificationType.jobPostCanceled:
        ref.invalidate(confirmedSchedulesProvider);
        ref.invalidate(waitlistPreviewsProvider);
      case AppNotificationType.successionOffer:
        ref.invalidate(waitlistPreviewsProvider);
      case AppNotificationType.surveyRequest:
        ref.invalidate(pendingSurveysProvider);
      case AppNotificationType.unfilledWarning:
      case AppNotificationType.unknown:
        break;
    }
  };
}, name: 'notificationArrivalHandlerProvider');

final notificationRuntimeProvider = Provider<NotificationRuntime>((ref) {
  final runtime = NotificationRuntime(
    enabled: ref.watch(notificationsEnabledProvider),
    deviceService: ref.watch(notificationDeviceServiceProvider),
    sseClient: ref.watch(notificationSseClientProvider),
    onRefresh: ref.read(notificationsProvider.notifier).refresh,
    onNotification: ref.watch(notificationArrivalHandlerProvider),
    // 대기열 변동 신호 — 순번은 서버가 계산하므로 대기 목록만 다시 받아온다.
    onQueueUpdate: (jobPostId) => ref.invalidate(waitlistPreviewsProvider),
    onNotificationOpened: () =>
        ref.read(appTabProvider.notifier).select(AppTab.notifications),
  );
  ref.onDispose(runtime.dispose);
  return runtime;
}, name: 'notificationRuntimeProvider');

class NotificationRuntime {
  NotificationRuntime({
    required this.enabled,
    required this.deviceService,
    required this.sseClient,
    required this.onRefresh,
    required this.onNotification,
    required this.onQueueUpdate,
    required this.onNotificationOpened,
  });

  final bool enabled;
  final NotificationDeviceService deviceService;
  final NotificationSseClient sseClient;
  final Future<void> Function() onRefresh;
  final NotificationEventHandler onNotification;
  final QueueUpdateHandler onQueueUpdate;
  final void Function() onNotificationOpened;

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  int? _memberId;

  Future<void> start(int memberId) async {
    if (!enabled) return;
    if (_memberId == memberId) return;
    stop();
    _memberId = memberId;

    try {
      // 승계 제안·설문 요청 푸시는 알림 탭을 한 번도 열지 않아도 도착해야 한다.
      // 특히 승계 제안은 시간 제한이 있어 놓치면 자리를 잃는다. 그래서 탭을
      // 누를 때까지 미루지 않고 여기서 권한부터 묻는다 — 등록 자체가 허용된
      // 뒤에만 되므로 요청과 등록은 한 묶음이어야 한다.
      await requestPermissionAndRegister();
    } catch (_) {
      // Token registration is retried on refresh and next app startup.
    }
    try {
      await onRefresh();
    } catch (_) {
      // 최초 목록 조회가 실패해도 SSE와 FCM 수신을 시작한다. 이후 실시간
      // 알림 또는 사용자의 새로고침으로 목록 상태를 복구할 수 있다.
    }
    sseClient.start(onNotification, onQueueUpdate: onQueueUpdate);

    _tokenSubscription = deviceService.onTokenRefresh.listen((token) async {
      try {
        await deviceService.registerToken(memberId, token);
      } catch (_) {
        // A later token refresh or app restart retries registration.
      }
    });
    _foregroundSubscription = deviceService.onForegroundMessage.listen((
      message,
    ) {
      final notification = _fromRemoteMessage(message);
      if (notification != null) {
        onNotification(notification);
      } else {
        unawaited(onRefresh());
      }
    });
    _openedSubscription = deviceService.onMessageOpenedApp.listen((_) {
      // [FE 연동 가이드]
      // 백그라운드 시스템 알림을 눌렀을 때 실행된다. 공고 상세 딥링크가
      // 확정되면 RemoteMessage.data의 type/jobPostId를 파싱해 여기서 라우팅한다.
      onNotificationOpened();
    });
    final initialMessage = await deviceService.getInitialMessage();
    if (initialMessage != null) {
      // [FE 연동 가이드]
      // 종료 상태에서 시스템 알림을 눌러 앱이 시작된 경우다. 위 클릭 처리와
      // 동일한 라우팅 규칙을 사용해야 두 상태의 사용자 경험이 일치한다.
      onNotificationOpened();
    }
  }

  Future<void> requestPermissionAndRegister() async {
    final memberId = _memberId;
    if (memberId == null) return;
    if (await deviceService.requestPermission()) {
      await deviceService.registerCurrentToken(memberId);
    }
  }

  void stop() {
    _memberId = null;
    sseClient.stop();
    sseClient.resetCursor();
    unawaited(_tokenSubscription?.cancel());
    unawaited(_foregroundSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    _tokenSubscription = null;
    _foregroundSubscription = null;
    _openedSubscription = null;
  }

  void dispose() => stop();

  AppNotification? _fromRemoteMessage(RemoteMessage message) {
    final data = message.data;
    final id = int.tryParse(data['notificationId'] ?? '');
    if (id == null) return null;

    final title = data['title'] ?? message.notification?.title ?? '';
    final body = data['body'] ?? message.notification?.body ?? '';
    if (title.isEmpty && body.isEmpty) return null;

    return AppNotification(
      id: id,
      type: AppNotificationType.fromWire(data['type'] ?? ''),
      title: title,
      body: body,
      jobPostId: int.tryParse(data['jobPostId'] ?? ''),
      expiresAt: parseKoreaLocalDateTime(data['expiresAt']),
      createdAt: message.sentTime ?? DateTime.now(),
      isRead: false,
    );
  }
}
