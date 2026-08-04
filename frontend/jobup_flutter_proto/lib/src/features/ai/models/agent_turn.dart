import 'agent_search_draft.dart';

/// `/api/ai/agent/start`·`/messages`가 돌려주는 한 턴의 응답.
class AgentTurn {
  const AgentTurn({
    required this.reply,
    required this.searchDraft,
    this.missingFields = const [],
    this.nextQuestion,
    this.exampleAnswers = const [],
    this.readyToSearch = false,
    this.nextAction = continueConversation,
  });

  factory AgentTurn.fromJson(Map<String, Object?> json) => AgentTurn(
    reply: json['reply'] as String? ?? '',
    searchDraft: switch (json['searchDraft']) {
      final Map<String, Object?> draft => AgentSearchDraft.fromJson(draft),
      _ => AgentSearchDraft.empty,
    },
    missingFields: _stringList(json['missingFields']),
    nextQuestion: json['nextQuestion'] as String?,
    exampleAnswers: _stringList(json['exampleAnswers']),
    readyToSearch: json['readyToSearch'] as bool? ?? false,
    nextAction: json['nextAction'] as String? ?? continueConversation,
  );

  static const continueConversation = 'CONTINUE_CONVERSATION';
  static const showJobResults = 'SHOW_JOB_RESULTS';

  /// 채팅 말풍선에 표시할 AI 답변.
  final String reply;

  /// 누적된 검색 조건. 다음 요청에 그대로 실어 보낸다.
  final AgentSearchDraft searchDraft;

  /// 아직 못 받은 필수 조건. 진행률 표시용.
  final List<String> missingFields;

  /// 다음에 표시할 질문. [isReadyToSearch]이면 null이다.
  final String? nextQuestion;

  /// 다음 질문 아래에 붙일 빠른 선택 예시.
  final List<String> exampleAnswers;

  final bool readyToSearch;
  final String nextAction;

  /// 조건 수집이 끝나 공고 목록으로 넘어가야 하는 상태.
  ///
  /// 서버는 같은 정보를 `readyToSearch`와 `nextAction` 두 형태로 주는데,
  /// 둘 중 하나만 봐도 되지만 어느 쪽이 빠져도 안전하도록 둘 다 본다.
  bool get isReadyToSearch => readyToSearch || nextAction == showJobResults;
}

List<String> _stringList(Object? value) => (value as List<Object?>? ?? const [])
    .whereType<String>()
    .toList(growable: false);
