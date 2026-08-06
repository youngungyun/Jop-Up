import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../ai/data/voice_recorder.dart';
import '../ai/models/agent_search_draft.dart';
import '../ai/models/agent_search_draft_mapper.dart';
import '../ai/providers/agent_conversation.dart';
import '../ai/providers/agent_providers.dart';
import '../ai/providers/stt_providers.dart';
import '../survey/models/employer_review_summary.dart';
import '../survey/providers/employer_review_providers.dart';
import 'job_eligibility.dart';
import 'models/job.dart';
import 'models/job_application.dart';
import 'providers/job_application_providers.dart';
import 'providers/job_providers.dart';
import 'widgets/slot_number_badge.dart';
import 'widgets/slot_urgency_color.dart';
import 'widgets/voice_assistant_mascot.dart';
import 'widgets/voice_record_button.dart';

Future<void> showVoiceSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _VoiceSheetContent(),
  );
}

const voiceTranscriptKey = ValueKey<String>('voice-transcript');
const voiceErrorKey = ValueKey<String>('voice-error');
const voiceAgentReplyKey = ValueKey<String>('voice-agent-reply');
const voiceAgentRetryKey = ValueKey<String>('voice-agent-retry');

class _VoiceSheetContent extends ConsumerStatefulWidget {
  const _VoiceSheetContent();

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
  void initState() {
    super.initState();
    // 화면 진입 시 한 번. 서버가 관심지역·경력·자격증을 읽어 첫 질문을 만들어 준다.
    unawaited(
      Future<void>.microtask(
        () => ref.read(agentConversationProvider.notifier).start(),
      ),
    );
  }

  @override
  void dispose() {
    if (_isListening) {
      unawaited(ref.read(voiceRecorderProvider).cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conversation = ref.watch(agentConversationProvider);
    // 조건이 다 모이면 대화를 끝내고 그 조건으로 공고를 조회한다.
    // 공고 조회는 에이전트가 아니라 프론트가 직접 한다.
    ref.listen(agentConversationProvider, (previous, next) {
      if (next.isReadyToSearch && previous?.isReadyToSearch != true) {
        _showJobResults(next.searchDraft);
      }
    });

    return SafeArea(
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
            // 고정 질문만 띄운다. reply는 "OO로 알겠습니다."(확인 문장) + 고정
            // 질문이라 앞부분이 바로 아래 '내가 말한 내용'과 겹치고, 첫 응답에는
            // "이전에 OO 경험이 있으시군요."까지 붙어 문장이 계속 길어진다.
            Semantics(
              liveRegion: true,
              child: WordWrapText(
                _question(conversation),
                key: voiceAgentReplyKey,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: VoiceAssistantMascot(
                state: _assistantStateFor(conversation),
                width: 150,
              ),
            ),
            // 내가 말한 내용은 제대로 알아들었는지 확인만 되면 되므로, 화면의
            // 주인공인 질문보다 조용하게 둔다.
            if (_transcript case final transcript?) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  liveRegion: true,
                  label: '음성 인식 결과: $transcript',
                  child: WordWrapText(
                    '"$transcript"',
                    key: voiceTranscriptKey,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, height: 1.4, color: muted),
                  ),
                ),
              ),
            ],
            if (_errorMessage ?? conversation.errorMessage
                case final errorMessage?) ...[
              const SizedBox(height: 12),
              // 오류는 마스코트·버튼과 같은 세로축에 놓는다. 위아래가 모두
              // 가운데 정렬이라 이것만 왼쪽에 붙으면 줄이 어긋나 보인다.
              // 폭을 다 줘야 textAlign이 실제로 먹는다.
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  liveRegion: true,
                  child: WordWrapText(
                    errorMessage,
                    key: voiceErrorKey,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF9C2F20),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
            // 502·504는 서버 draft가 갱신되지 않은 채 실패한 것이라, 같은 답변을
            // 그대로 다시 보내면 진행 상황을 잃지 않는다.
            if (conversation.canRetry) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  key: voiceAgentRetryKey,
                  onPressed: _isBusy(conversation)
                      ? null
                      : ref.read(agentConversationProvider.notifier).retry,
                  child: const Text('다시 시도하기'),
                ),
              ),
            ],
            // 첫 턴이 아니면 예시도 여백도 두지 않는다.
            if (_quickAnswers(conversation).isNotEmpty) ...[
              const SizedBox(height: 12),
              if (_quickAnswersAreHints(conversation)) ...[
                Text(
                  '이렇게 말해 보세요',
                  style: TextStyle(fontSize: 15, color: muted),
                ),
                const SizedBox(height: 8),
              ],
            ],
            ..._quickAnswers(conversation).map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  onPressed: _isBusy(conversation) ? null : () => _send(text),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 60),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    // 예시 문장은 서버가 준다. 길이를 알 수 없으므로 낱말이
                    // 가운데서 잘리지 않게 묶어 둔다.
                    child: WordWrapText(text),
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
                isProcessing: _isProcessing || conversation.isSending,
                amplitudes: _amplitudes,
                onPressed: _isBusy(conversation) && !_isListening
                    ? null
                    : _toggleRecording,
              ),
            ),
            // 서버는 지역·일·날짜·시간 네 가지가 다 차야 결과로 넘어간다.
            // 원하는 게 분명한 사람에게는 나머지 질문이 군더더기라, 지금까지
            // 말한 조건만으로 바로 찾을 길을 열어 둔다. 아직 아무 말도 안 한
            // 상태에서는 거를 조건이 없으니 첫 턴에는 내보내지 않는다.
            if (!_isFirstTurn(conversation)) ...[
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _isBusy(conversation)
                      ? null
                      : () => _showJobResults(conversation.searchDraft),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const WordWrapText('이대로 찾아보기'),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Center(
              child: WordWrapText(
                '일자리 찾기에만 사용해요',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isBusy(AgentConversationState conversation) =>
      _isListening || _isProcessing || conversation.isSending;

  /// 첫 답변 전에만 보여주는 말하기 예시.
  ///
  /// 서버의 `exampleAnswers`는 쓰지 않는다. 매 턴 선택지를 띄우면 원하는 답이
  /// 없을 때마다 결국 음성으로 다시 말해야 해서 누르는 품만 늘어난다. 대화는
  /// 음성으로 진행하고, 버튼은 "이런 식으로 말하면 된다"를 처음 한 번만 보여준다.
  static const _speakingExamples = [
    '내일 오전에 3시간 일하고 싶어요',
    '집에서 가까운 포장 일을 찾아줘',
    '광주 북구에서 카페 일 찾아줘',
  ];

  /// 사용자가 아직 한 번도 답하지 않았는지.
  bool _isFirstTurn(AgentConversationState conversation) =>
      !conversation.messages.any((message) => message.isFromUser);

  /// 첫 화면에만 보여줄 버튼.
  ///
  /// 관심 지역이 여러 곳이면 서버가 지역명을 예시로 보내준다. 질문 문장에서
  /// 덜어낸 그 목록이 여기로 온다. 없으면 말하기 예시를 대신 보여준다.
  List<String> _quickAnswers(AgentConversationState conversation) {
    if (!_isFirstTurn(conversation)) return const [];
    return conversation.exampleAnswers.isNotEmpty
        ? conversation.exampleAnswers
        : _speakingExamples;
  }

  /// 말하기 예시일 때만 안내 문구를 붙인다. 지역명 목록은 그 자체로 답이라
  /// 설명이 필요 없다.
  bool _quickAnswersAreHints(AgentConversationState conversation) =>
      conversation.exampleAnswers.isEmpty;

  /// 화면 상단에 띄울 질문 한 문장.
  ///
  /// 관심 지역이 여러 곳이면 서버가 질문 뒤에 지역명을 괄호로 붙여 보낸다
  /// ("...어디에서 일하고 싶으세요? (광주광역시 북구, 광주광역시 서구)").
  /// 지역명은 예시 버튼으로도 따로 오므로 문장에서는 덜어낸다.
  String _question(AgentConversationState conversation) {
    final question = conversation.lastQuestion;
    if (question == null || question.isEmpty) return '어떤 일을 찾으세요?';
    return question.replaceFirst(RegExp(r'\s*\([^()]*\)\s*$'), '');
  }

  VoiceAssistantState _assistantStateFor(AgentConversationState conversation) {
    if (_assistantState == VoiceAssistantState.apology) return _assistantState;
    if (conversation.errorMessage != null) return VoiceAssistantState.apology;
    if (conversation.isSending) return VoiceAssistantState.searching;
    return _assistantState;
  }

  Future<void> _send(String message) async {
    setState(() {
      _transcript = message;
      _errorMessage = null;
      _assistantState = VoiceAssistantState.answering;
    });
    await ref.read(agentConversationProvider.notifier).send(message);
  }

  /// 모인 조건을 넘기고 결과 화면으로 이동한다.
  ///
  /// 홈 목록은 건드리지 않는다. AI가 찾은 결과는 전용 화면에서만 보여줘서,
  /// 사용자가 뒤로 가면 원래 보던 목록이 그대로 남아 있게 한다.
  void _showJobResults(AgentSearchDraft draft) {
    ref
        .read(jobSearchFiltersProvider.notifier)
        .apply(draft.toJobSearchFilters());
    // 다음에 열 때는 새 대화로 시작한다.
    ref.read(agentConversationProvider.notifier).reset();
    if (!mounted) return;

    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.pushNamed(AppRoutes.aiJobResults);
  }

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
        _isProcessing = false;
      });
      // 받아쓴 문장을 그대로 에이전트 답변으로 보낸다.
      await ref.read(agentConversationProvider.notifier).send(result.text);
      return;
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
      // 바로 아래에 다시 말할 버튼이 있으므로 "다시 시도해 주세요"까지 붙이지
      // 않는다. 문장이 길어질수록 두 줄로 넘어가 정작 원인이 늦게 읽힌다.
      _errorMessage = switch (error) {
        MicrophonePermissionDeniedException() => '마이크 권한을 허용해 주세요',
        EmptyRecordingException() => '소리가 들리지 않았어요',
        _ => '음성을 알아듣지 못했어요',
      };
    });
  }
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
    // 내 자격증·신뢰 점수로 이 공고에 신청할 수 있는지. 목록 카드와 같은 규칙.
    final eligibility = evaluateJobEligibility(ref, job);
    final blockedByRequirement = !alreadyApplied && !eligibility.meets;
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
              // 자리가 다 차면 remainingSlotsLabel 자체가 '대기 신청 가능'이라
              // 따로 칩을 덧붙이지 않는다. 모래시계 아이콘으로만 구분한다.
              Chip(
                avatar: Icon(
                  job.isWaitlistOnly
                      ? Icons.hourglass_top
                      : Icons.people_outline,
                  size: 18,
                ),
                label: Text(job.remainingSlotsLabel),
              ),
            ],
          ),
          const SizedBox(height: 18),
          InfoRow('언제', job.time),
          // 주소에 이미 '서구'가 들어 있으면 지역명을 또 붙이지 않는다.
          InfoRow(
            '어디서',
            job.place.contains(job.district)
                ? job.place
                : '${job.place}\n${job.district}',
          ),
          InfoRow('할 일', job.task),
          // "받는 돈"만으로는 시급으로 오해할 수 있다. 근무를 마쳤을 때 받는
          // 총액이라는 걸 금액 옆에 밝힌다.
          InfoRow('받는 돈', '총 지급액 ${job.pay}\n퇴근 확인 후 바로 지급'),
          // 남은 자리는 목록 카드와 같은 색을 쓴다. 목록에서 빨갛던 자리가
          // 상세에서 검게 보이면 서두르라는 신호가 사라진다.
          InfoRow.rich('모집 현황', [
            TextSpan(text: '정원 ${job.recruitCount}명 · '),
            TextSpan(
              text: job.remainingSlotsLabel,
              style: TextStyle(color: job.slotUrgency.color),
            ),
          ]),
          InfoRow(
            '신청 조건',
            job.qualifications.isEmpty
                ? '신청할 때 확인해 드려요'
                : job.qualifications.join('\n'),
          ),
          if (job.employerDisplayName.isNotEmpty)
            InfoRow(
              '고용주',
              job.employerVerified
                  ? '${job.employerDisplayName}\n연락처 인증 완료'
                  : job.employerDisplayName,
            ),
          // 목업 공고에는 회원 ID가 없어 평가를 불러올 수 없다.
          if (job.employerId case final employerId?)
            _EmployerReviewSection(employerId: employerId),
          const SizedBox(height: 24),
          // 신청 조건(자격증·신뢰 점수)을 못 갖췄으면 이유를 밝히고 버튼을 잠근다.
          if (blockedByRequirement && eligibility.reason != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFDAD2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '이 일자리는 신청 조건이 있어요\n${eligibility.reason!}',
                style: const TextStyle(height: 1.5, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
          ],
          FilledButton(
            onPressed: (alreadyApplied || blockedByRequirement)
                ? null
                : () {
                    Navigator.pop(context);
                    showApplyConfirm(context, job);
                  },
            child: Text(
              alreadyApplied
                  ? '이미 신청한 공고예요'
                  : blockedByRequirement
                  ? '신청 조건 미충족'
                  : job.applicationButtonLabel,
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

/// 이 구인자와 함께 일한 사람들이 남긴 평가.
///
/// 구인자는 이름 말고 보여줄 정보가 없어(가입 때 성명만 받는다) 신뢰 판단의
/// 근거가 이 평가뿐이다. 그래서 별도 화면으로 빼지 않고 신청 버튼 바로 위에 둔다.
class _EmployerReviewSection extends ConsumerWidget {
  const _EmployerReviewSection({required this.employerId});

  final int employerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryState = ref.watch(employerReviewSummaryProvider(employerId));
    return summaryState.when(
      data: (summary) => _EmployerReviewCard(summary: summary),
      // 신청에 꼭 필요한 정보는 아니라, 불러오는 중이거나 실패했으면 자리를
      // 비워 둔다. 공고 상세에 오류 상자를 띄워 신청을 방해할 이유가 없다.
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
    );
  }
}

class _EmployerReviewCard extends StatelessWidget {
  const _EmployerReviewCard({required this.summary});

  final EmployerReviewSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: blueSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.how_to_reg_outlined, size: 20, color: blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '함께 일한 분들의 평가',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!summary.hasReviews)
            const Text(
              '아직 평가가 없어요. 첫 근무자가 되실 수 있어요.',
              style: TextStyle(color: muted),
            )
          else ...[
            Text(summary.basisLabel, style: const TextStyle(color: muted)),
            const SizedBox(height: 12),
            // 항목을 흰 판 위에 얹고 줄로 나눈다. 카드 배경(연파랑)에 글자만
            // 늘어놓으면 세 줄이 한 덩어리로 뭉쳐 보여서, 어느 수치가 어느
            // 항목의 것인지 훑어서 읽기 어렵다.
            Container(
              decoration: BoxDecoration(
                color: paper,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  for (final (index, item) in summary.items.indexed) ...[
                    if (index > 0) const Divider(height: 1, color: line),
                    _EmployerReviewRow(item: item),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 스킵·미응답이 최고점으로 채워지므로, 밝히지 않으면 이 수치를
            // 실제 응답만 센 것으로 읽게 된다.
            const Text(
              '답하지 않은 평가는 "문제 없었음"으로 봐요.',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmployerReviewRow extends StatelessWidget {
  const _EmployerReviewRow({required this.item});

  final EmployerReviewItem item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            item.label,
            style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3),
          ),
        ),
        const SizedBox(width: 12),
        // 결국 눈이 먼저 가야 하는 건 숫자다. 크기·색·굵기를 한꺼번에 올린다.
        Text(
          item.percentLabel,
          style: const TextStyle(
            color: blue,
            fontWeight: FontWeight.w800,
            fontSize: 20,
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
      // 하단 시스템 내비게이션 바(3버튼 등)에 '돌아가기'가 가리지 않도록
      // 아래 여백에 시스템 영역만큼을 더한다.
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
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
                    job.isWaitlistOnly ? '이 일자리에 대기 신청할까요?' : '이 일자리를 신청할까요?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  const WordWrapText(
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
                      '꼭 알아두세요\n근무 직전에 취소하거나 나오지 않으면 운영 정책에 따라 활동이 제한될 수 있어요.',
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
              // 하단 시스템 내비게이션 바에 '신청 취소하기'가 가리지 않도록
              // 아래 여백에 시스템 영역만큼을 더한다.
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.viewPaddingOf(context).bottom,
              ),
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
          // 줄 구성은 그대로 두고 금액만 굵게 세운다. 세 줄이 같은 무게로
          // 흘러가면 정작 확인해야 할 금액이 묻힌다.
          Semantics(
            label:
                '${job.day} · ${job.time}\n${job.place}\n'
                '총 지급액 ${job.pay} — 퇴근 확인 즉시 지급',
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: keepWordsWhole(
                      '${job.day} · ${job.time}\n${job.place}\n',
                    ),
                  ),
                  TextSpan(
                    text: keepWordsWhole('총 지급액 ${job.pay}'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: keepWordsWhole(' — 퇴근 확인 즉시 지급')),
                ],
              ),
              style: const TextStyle(fontSize: 18, height: 1.6),
            ),
          ),
        ],
      ),
    ),
  );
}
