import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';

enum WaitlistResponse {
  declined('이번 제안은 정중히 거절했어요'),
  accepted('참여한다고 답했어요 · 근무 확정');

  const WaitlistResponse(this.message);

  final String message;
}

// 대기 제안 카드 색. 기본은 '지금 답해야 한다'는 뜻의 주황이고,
// 참여를 누르면 확정을 뜻하는 초록으로 바꾼다.
// 초록 값은 정산·일정 화면에서 쓰는 것과 같다.
const _pendingSurface = Color(0xFFFFDAD2);
const _pendingAccent = Color(0xFFA53B2A);
const _acceptedSurface = Color(0xFFE0EADF);
const _acceptedAccent = Color(0xFF315D3A);

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool _hasUnreadNotifications = true;
  WaitlistResponse? _waitlistResponse;

  @override
  Widget build(BuildContext context) {
    final accepted = _waitlistResponse == WaitlistResponse.accepted;
    final surface = accepted ? _acceptedSurface : _pendingSurface;
    final accent = accepted ? _acceptedAccent : _pendingAccent;

    return ListView(
      padding: AppSizing.pagePadding,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 글꼴을 키우면 좁은 화면(320px)에서 제목과 버튼이 부딪힌다.
            // 버튼은 온전히 두고 제목이 남는 폭만 쓰게 한다.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '놓치면 안 되는 소식',
                    style: TextStyle(color: blue, fontWeight: FontWeight.w800),
                  ),
                  Text('알림', style: Theme.of(context).textTheme.headlineLarge),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() => _hasUnreadNotifications = false);
                showAppSnackBar(context, '모든 알림을 읽음으로 표시했어요.');
              },
              child: const Text('모두 읽음'),
            ),
          ],
        ),
        Text(_hasUnreadNotifications ? '새 알림 2개가 있어요.' : '새 알림이 없어요.'),
        const SizedBox(height: 18),
        Card(
          color: surface,
          child: Padding(
            padding: const EdgeInsets.all(AppSizing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      accepted ? '참여 확정' : '대기 신청',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text('방금 전', style: TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('빈자리가 났어요', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 5),
                const Text('대기하신 하남동 물류센터 소포 분류에 지금 참여할 수 있어요.'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white70,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _waitlistResponse?.message ??
                        '오늘 오후 6:00~10:00\n54,000원 · 12분 안에 알려주세요',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (_waitlistResponse == null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(
                            () => _waitlistResponse = WaitlistResponse.declined,
                          ),
                          child: const Text('이번엔 안 할게요'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => setState(
                            () => _waitlistResponse = WaitlistResponse.accepted,
                          ),
                          child: const Text('할게요'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const NotificationTile(
          icon: Icons.schedule,
          type: '근무 안내',
          title: '오늘 오후 2시에 근무가 있어요',
          text: '송정동 반찬가게로 오후 1시 50분까지 도착해 주세요.',
        ),
        const SizedBox(height: 12),
        const NotificationTile(
          icon: Icons.payments_outlined,
          type: '정산 완료',
          title: '39,000원이 들어왔어요',
          text: '신창동 꽃가게 포장 근무 정산이 끝났습니다.',
        ),
        const SizedBox(height: 12),
        const NotificationTile(
          icon: Icons.check_circle_outline,
          type: '신청 확정',
          title: '수완동 마트 진열 보조가 확정됐어요',
          text: '7월 16일 목요일 오전 9시 근무예요.',
        ),
      ],
    );
  }
}
