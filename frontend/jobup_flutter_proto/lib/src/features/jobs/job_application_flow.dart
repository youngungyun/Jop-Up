import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../ai/data/voice_recorder.dart';
import '../ai/providers/stt_providers.dart';
import 'models/job.dart';
import 'models/job_application.dart';
import 'providers/job_application_providers.dart';
import 'providers/job_providers.dart';
import 'widgets/slot_number_badge.dart';
import 'widgets/voice_assistant_mascot.dart';
import 'widgets/voice_record_button.dart';

Future<void> showVoiceSheet(
  BuildContext context,
  VoidCallback applyFilter,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _VoiceSheetContent(applyFilter: applyFilter),
  );
}

const voiceTranscriptKey = ValueKey<String>('voice-transcript');
const voiceErrorKey = ValueKey<String>('voice-error');

class _VoiceSheetContent extends ConsumerStatefulWidget {
  const _VoiceSheetContent({required this.applyFilter});

  final VoidCallback applyFilter;

  @override
  ConsumerState<_VoiceSheetContent> createState() => _VoiceSheetContentState();
}

class _VoiceSheetContentState extends ConsumerState<_VoiceSheetContent> {
  VoiceAssistantState _assistantState = VoiceAssistantState.idle;
  bool _isListening = false;
  bool _isProcessing = false;
  String? _transcript;
  String? _errorMessage;

  /// 듣는 동안 파형에 흘려보낼 마이크 입력 세기.
  ///
  /// 녹음을 시작할 때 한 번만 잡아 둔다. build마다 새로 만들면 구독이 끊겼다
  /// 붙기를 반복해 파형이 끊긴다.
  Stream<double>? _amplitudes;

  @override
  void dispose() {
    if (_isListening) {
      unawaited(ref.read(voiceRecorderProvider).cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '일자리 도우미',
            style: TextStyle(color: blue, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            '어떤 일을 찾으세요?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            '편하게 말씀하거나, 아래 문장을 눌러도 돼요.',
            style: TextStyle(fontSize: 17, height: 1.4),
          ),
          const SizedBox(height: 8),
          Center(child: VoiceAssistantMascot(state: _assistantState)),
          if (kDebugMode) ...[
            const SizedBox(height: 8),
            _VoiceAssistantPreview(
              selectedState: _assistantState,
              onSelected: (state) => setState(() => _assistantState = state),
            ),
          ],
          if (_transcript case final transcript?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              label: '음성 인식 결과: $transcript',
              child: Card(
                key: voiceTranscriptKey,
                color: blueSoft,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.format_quote, color: blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          transcript,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (_errorMessage case final errorMessage?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                errorMessage,
                key: voiceErrorKey,
                style: const TextStyle(
                  color: Color(0xFF9C2F20),
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...[
            '내일 오전에 3시간 일하고 싶어요',
            '집에서 가까운 포장 일을 찾아줘',
            '제가 신청할 수 있는 일만 보여줘',
          ].map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: _isListening || _isProcessing
                    ? null
                    : () {
                        Navigator.pop(context);
                        widget.applyFilter();
                      },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 60),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(text),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 주 버튼은 폭을 다 쓴다. 아래 문장 버튼들이 전폭인데 이것만 짧으면
          // 가장 중요한 버튼이 되레 작아 보이고, 누를 자리도 좁아진다.
          SizedBox(
            width: double.infinity,
            child: VoiceRecordButton(
              isListening: _isListening,
              isProcessing: _isProcessing,
              amplitudes: _amplitudes,
              onPressed: _isProcessing ? null : _toggleRecording,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              '말씀하신 내용은 일자리를 찾는 데만 사용해요.',
              style: TextStyle(fontSize: 14, color: muted),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _toggleRecording() =>
      _isListening ? _stopAndTranscribe() : _startRecording();

  Future<void> _startRecording() async {
    setState(() {
      _isProcessing = true;
      _transcript = null;
      _errorMessage = null;
    });
    try {
      final recorder = ref.read(voiceRecorderProvider);
      await recorder.start();
      if (!mounted) {
        await recorder.cancel();
        return;
      }
      setState(() {
        _isListening = true;
        _assistantState = VoiceAssistantState.listening;
        // 여러 번 구독해도 각자 값을 받도록 브로드캐스트로 감싼다.
        _amplitudes = recorder.amplitudes.asBroadcastStream();
      });
    } catch (error) {
      if (!mounted) return;
      _showRecordingError(error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _stopAndTranscribe() async {
    setState(() {
      _isListening = false;
      _isProcessing = true;
      _assistantState = VoiceAssistantState.searching;
      _errorMessage = null;
      _amplitudes = null;
    });
    try {
      final audio = await ref.read(voiceRecorderProvider).stop();
      final result = await ref.read(sttRepositoryProvider).transcribe(audio);
      if (!mounted) return;
      setState(() {
        _transcript = result.text;
        _assistantState = VoiceAssistantState.answering;
      });
    } catch (error) {
      if (!mounted) return;
      _showRecordingError(error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showRecordingError(Object error) {
    setState(() {
      _isListening = false;
      _amplitudes = null;
      _assistantState = VoiceAssistantState.apology;
      _errorMessage = switch (error) {
        MicrophonePermissionDeniedException() =>
          '음성 입력을 사용하려면 마이크 권한을 허용해 주세요.',
        EmptyRecordingException() => '녹음된 음성이 없습니다. 다시 눌러 말씀해 주세요.',
        _ => '음성을 글로 바꾸지 못했어요. 잠시 후 다시 시도해 주세요.',
      };
    });
  }
}

class _VoiceAssistantPreview extends StatelessWidget {
  const _VoiceAssistantPreview({
    required this.selectedState,
    required this.onSelected,
  });

  final VoiceAssistantState selectedState;
  final ValueChanged<VoiceAssistantState> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '모션 미리보기',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: muted),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: VoiceAssistantState.values
            .map(
              (state) => ChoiceChip(
                key: state.previewKey,
                label: Text(state.previewLabel),
                selected: state == selectedState,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSelected(state),
              ),
            )
            .toList(),
      ),
    ],
  );
}

Future<void> showJobSheet(BuildContext context, String jobId) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _JobDetailSheet(jobId: jobId),
  );
}

class _JobDetailSheet extends ConsumerStatefulWidget {
  const _JobDetailSheet({required this.jobId});

  final String jobId;

  @override
  ConsumerState<_JobDetailSheet> createState() => _JobDetailSheetState();
}

class _JobDetailSheetState extends ConsumerState<_JobDetailSheet> {
  late Future<Job> _jobFuture = _load();

  Future<Job> _load() => ref.read(jobRepositoryProvider).getJob(widget.jobId);

  void _retry() {
    final nextRequest = _load();
    setState(() {
      _jobFuture = nextRequest;
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FutureBuilder<Job>(
      future: _jobFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('공고 상세 정보를 불러오지 못했어요.'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _retry, child: const Text('다시 시도')),
              ],
            ),
          );
        }
        return _JobDetailContent(job: snapshot.requireData);
      },
    ),
  );
}

class _JobDetailContent extends ConsumerWidget {
  const _JobDetailContent({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alreadyApplied = ref.watch(
      activeJobApplicationsProvider.select(
        (applications) => applications.containsKey(job.id),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '신청 전에 확인해요',
            style: TextStyle(color: blue, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(job.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(job.day)),
              Chip(
                avatar: const Icon(Icons.people_outline, size: 18),
                label: Text(job.remainingSlotsLabel),
              ),
              if (job.isWaitlistOnly)
                const Chip(
                  avatar: Icon(Icons.hourglass_top, size: 18),
                  label: Text('대기 신청 가능'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          InfoRow('언제', job.time),
          InfoRow('어디서', '${job.place}\n${job.district}'),
          _StackedJobInfo(label: '할 일', value: job.task),
          InfoRow('받는 돈', '${job.pay}\n퇴근 확인 후 바로 지급'),
          InfoRow('모집 현황', job.recruitStatusLabel),
          InfoRow(
            '신청 조건',
            job.qualifications.isEmpty
                ? '신청할 때 서버에서 확인해요'
                : job.qualifications.join('\n'),
          ),
          if (job.employerDisplayName.isNotEmpty)
            InfoRow(
              '고용주',
              job.employerVerified
                  ? '${job.employerDisplayName}\n연락처 인증 완료'
                  : job.employerDisplayName,
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: alreadyApplied
                ? null
                : () {
                    Navigator.pop(context);
                    showApplyConfirm(context, job);
                  },
            child: Text(
              alreadyApplied ? '이미 신청한 공고예요' : job.applicationButtonLabel,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              job.isWaitlistOnly
                  ? '자리가 나면 순서대로 알려드려요.'
                  : '자리가 모두 차면 대기 순번을 알려드려요.',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _StackedJobInfo extends StatelessWidget {
  const _StackedJobInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: muted, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: value,
          excludeSemantics: true,
          child: Wrap(
            spacing: 4,
            runSpacing: 2,
            children: value
                .split(' ')
                .map(
                  (word) => Text(
                    word,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    ),
  );
}

Future<void> showApplyConfirm(BuildContext context, Job job) {
  return Navigator.of(
    context,
  ).pushNamed(AppRoutes.jobApplicationConfirm, arguments: job);
}

class JobApplicationPage extends ConsumerWidget {
  const JobApplicationPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jobApplicationProvider);
    final controller = ref.read(jobApplicationProvider.notifier);

    if (controller.activeJobId != job.id) {
      return _ApplicationConfirmation(job: job);
    }

    return state.when(
      data: (outcome) => switch (outcome) {
        JobApplicationConfirmed result => _ApplicationResultPage(
          job: job,
          icon: Icons.check,
          title: '근무가 확정됐어요!',
          message: result.message,
          applicationId: result.applicationId,
        ),
        JobApplicationWaitlisted result => _ApplicationResultPage(
          job: job,
          icon: Icons.hourglass_top,
          title: '대기 ${result.position}번으로 등록됐어요',
          message: result.message,
          applicationId: result.applicationId,
          waitlistPosition: result.position,
        ),
        JobApplicationUnavailable result => _ApplicationResultPage(
          job: job,
          icon: Icons.info_outline,
          title: '지금은 신청할 수 없어요',
          message: result.reason,
        ),
        JobApplicationCancelled result => _ApplicationResultPage(
          job: job,
          icon: Icons.check_circle_outline,
          title: result.message,
          message: result.penaltyNotice ?? '취소 결과가 일정에 반영됐어요.',
        ),
        null => _ApplicationConfirmation(job: job),
      },
      loading: () => const _ApplicationLoadingPage(),
      error: (error, stackTrace) => const _ApplicationErrorPage(),
    );
  }
}

class _ApplicationConfirmation extends ConsumerWidget {
  const _ApplicationConfirmation({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('신청 전 확인')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 시니어용으로 폰트를 키우면 작은 화면에서 세로가 넘칠 수 있어,
          // 안내 영역은 스크롤 가능하게 두고 버튼만 하단에 고정한다.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 18),
                  Text(
                    job.isWaitlistOnly
                        ? '이 일자리에 대기 신청할까요?'
                        : '이 일자리를 신청할까요?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '신청 결과는 확정, 대기 또는 신청 불가로 안내돼요.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SummaryCard(job),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFDAD2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      '꼭 알아두세요\n근무 직전에 취소하거나 나오지 않으면 서버 정책에 따라 활동이 제한될 수 있어요.',
                      style: TextStyle(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () =>
                ref.read(jobApplicationProvider.notifier).submit(job),
            child: Text(job.isWaitlistOnly ? '대기 신청하기' : '신청하기'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('돌아가기'),
          ),
        ],
      ),
    ),
  );
}

class _ApplicationLoadingPage extends StatelessWidget {
  const _ApplicationLoadingPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    body: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 18),
          Text('신청 결과를 확인하고 있어요.'),
        ],
      ),
    ),
  );
}

class _ApplicationErrorPage extends ConsumerWidget {
  const _ApplicationErrorPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off, size: 64, color: muted),
          const SizedBox(height: 18),
          Text(
            '신청 결과를 확인하지 못했어요',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('연결을 확인한 뒤 다시 시도해 주세요.'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => ref.read(jobApplicationProvider.notifier).retry(),
            child: const Text('다시 시도'),
          ),
          const SizedBox(height: 10),
          const _DebugApplicationPreviewButton(),
          TextButton(
            onPressed: () {
              ref.read(jobApplicationProvider.notifier).reset();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('홈으로 돌아가기'),
          ),
        ],
      ),
    ),
  );
}

class _ApplicationResultPage extends ConsumerStatefulWidget {
  const _ApplicationResultPage({
    required this.job,
    required this.icon,
    required this.title,
    required this.message,
    this.applicationId,
    this.waitlistPosition,
  });

  final Job job;
  final IconData icon;
  final String title;
  final String message;
  final String? applicationId;
  final int? waitlistPosition;

  @override
  ConsumerState<_ApplicationResultPage> createState() =>
      _ApplicationResultPageState();
}

class _ApplicationResultPageState
    extends ConsumerState<_ApplicationResultPage> {
  // 대기 순번이 없으면(확정/불가/취소) 롤링이 없으니 처음부터 바로 보여준다.
  // 대기 순번이 있으면 릴이 멈춘 뒤에야 나머지 설명이 나타난다.
  late bool _revealed = widget.waitlistPosition == null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    // 시니어용으로 폰트를 키우면 작은 화면에서 세로가 넘칠 수 있다. 내용이
    // 화면보다 작으면 Spacer로 가운데 정렬, 넘치면 스크롤되도록 감싼다.
    body: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Spacer(),
          if (widget.waitlistPosition case final position?)
            SlotNumberBadge(
              target: position,
              size: 84,
              itemExtent: 44,
              fontSize: 32,
              onSpinStart: () => setState(() => _revealed = false),
              onSettled: () => setState(() => _revealed = true),
            )
          else
            CircleAvatar(
              radius: 42,
              backgroundColor: blue,
              child: Icon(widget.icon, size: 48, color: Colors.white),
            ),
          const SizedBox(height: 20),
          AnimatedOpacity(
            opacity: _revealed ? 1 : 0,
            // 숨길 때는 즉시, 확정돼서 보여줄 때만 부드럽게 페이드인한다.
            // 둘 다 서서히 하면 새 숫자가 이미 도는 동안 옛 텍스트가 남아
            // 스포일러가 된다.
            duration: _revealed
                ? const Duration(milliseconds: 300)
                : Duration.zero,
            child: Column(
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(widget.message, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                SummaryCard(widget.job),
              ],
            ),
          ),
          const Spacer(),
          AnimatedOpacity(
            opacity: _revealed ? 1 : 0,
            // 숨길 때는 즉시, 확정돼서 보여줄 때만 부드럽게 페이드인한다.
            // 둘 다 서서히 하면 새 숫자가 이미 도는 동안 옛 텍스트가 남아
            // 스포일러가 된다.
            duration: _revealed
                ? const Duration(milliseconds: 300)
                : Duration.zero,
            child: Column(
              children: [
                const _DebugApplicationPreviewButton(),
                if (kDebugMode) const SizedBox(height: 10),
                FilledButton(
                  onPressed: !_revealed
                      ? null
                      : () {
                          final controller = ref.read(
                            jobApplicationProvider.notifier,
                          );
                          controller.reset();
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                          // 화면 전환이 끝난 뒤 목록·일정 캐시를 갱신한다.
                          // (전환 프레임 중에 무효화하면 빌드 도중 리빌드 요청이 된다)
                          Future<void>.delayed(
                            const Duration(milliseconds: 400),
                            controller.invalidateAffectedViews,
                          );
                        },
                  child: const Text('홈으로 돌아가기'),
                ),
                if (widget.applicationId case final id?)
                  TextButton(
                    onPressed: !_revealed
                        ? null
                        : () => _confirmCancellation(context, ref, id),
                    child: const Text('신청 취소하기'),
                  )
                else
                  const SizedBox(height: 12),
              ],
            ),
          ),
        ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _confirmCancellation(
    BuildContext context,
    WidgetRef ref,
    String applicationId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('신청을 취소할까요?'),
        content: const Text('취소 시점에 따른 제한이나 불이익은 서버의 취소 결과로 안내해요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('계속 참여하기'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('신청 취소'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(jobApplicationProvider.notifier).cancel(applicationId);
    }
  }
}

class _DebugApplicationPreviewButton extends ConsumerWidget {
  const _DebugApplicationPreviewButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDebugMode) return const SizedBox.shrink();

    return OutlinedButton.icon(
      onPressed: () => _showPreviewSheet(context, ref),
      icon: const Icon(Icons.visibility_outlined),
      label: const Text('다른 신청 결과 미리보기'),
    );
  }

  Future<void> _showPreviewSheet(BuildContext context, WidgetRef ref) {
    final controller = ref.read(jobApplicationProvider.notifier);
    final applicationId = 'preview-${controller.activeJobId ?? 'application'}';

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '개발용 신청 결과 미리보기',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('실제 신청이나 서버 데이터는 변경하지 않아요.'),
              const SizedBox(height: 12),
              _PreviewTile(
                label: '확정 결과 보기',
                icon: Icons.check_circle_outline,
                onTap: () => _select(
                  sheetContext,
                  () => controller.debugPreview(
                    JobApplicationConfirmed(applicationId: applicationId),
                  ),
                ),
              ),
              _PreviewTile(
                label: '대기 결과 보기',
                icon: Icons.hourglass_top,
                onTap: () => _select(
                  sheetContext,
                  () => controller.debugPreview(
                    JobApplicationWaitlisted(
                      applicationId: applicationId,
                      position: 3,
                    ),
                  ),
                ),
              ),
              _PreviewTile(
                label: '신청 불가 결과 보기',
                icon: Icons.info_outline,
                onTap: () => _select(
                  sheetContext,
                  () => controller.debugPreview(
                    const JobApplicationUnavailable(
                      reason: '필수 자격 조건을 충족하지 못했어요.',
                    ),
                  ),
                ),
              ),
              _PreviewTile(
                label: '오류 결과 보기',
                icon: Icons.wifi_off,
                onTap: () =>
                    _select(sheetContext, controller.debugPreviewError),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _select(BuildContext context, VoidCallback update) {
    Navigator.pop(context);
    update();
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: blue),
    title: Text(label),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class SummaryCard extends StatelessWidget {
  const SummaryCard(this.job, {super.key});

  final Job job;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 시니어 가독성을 위해 하얀 박스 안 문구를 전반적으로 키운다.
          Text(
            job.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${job.day} · ${job.time}\n${job.place}\n${job.pay} — 퇴근 확인 즉시 지급',
            style: const TextStyle(fontSize: 18, height: 1.6),
          ),
        ],
      ),
    ),
  );
}
