import '../models/agent_search_draft.dart';
import '../models/agent_turn.dart';

/// 채팅 화면에 표시할 말풍선 하나. 서버에는 보내지 않는다(서버는 최신
/// `message` 1개와 `searchDraft`만 본다).
class AgentChatMessage {
  const AgentChatMessage.fromUser(this.text) : isFromUser = true;
  const AgentChatMessage.fromAgent(this.text) : isFromUser = false;

  final String text;
  final bool isFromUser;
}

/// 대화 한 판의 상태.
///
/// 서버가 상태를 저장하지 않으므로 [searchDraft]와 [lastQuestion]을 여기서
/// 들고 있다가 매 요청에 그대로 되돌려준다. 앱을 껐다 켜면 처음부터 다시
/// 시작한다(별도 로컬 저장은 하지 않는다).
class AgentConversationState {
  const AgentConversationState({
    this.messages = const [],
    this.searchDraft = AgentSearchDraft.empty,
    this.lastQuestion,
    this.exampleAnswers = const [],
    this.missingFields = const [],
    this.isStarted = false,
    this.isSending = false,
    this.isReadyToSearch = false,
    this.errorMessage,
    this.retryableMessage,
  });

  final List<AgentChatMessage> messages;
  final AgentSearchDraft searchDraft;
  final String? lastQuestion;
  final List<String> exampleAnswers;
  final List<String> missingFields;
  final bool isStarted;
  final bool isSending;
  final bool isReadyToSearch;
  final String? errorMessage;

  /// 실패해서 다시 보낼 수 있는 답변. 502/504는 서버 상태가 바뀌지 않았으므로
  /// 같은 내용을 그대로 재전송하면 된다. `/start` 실패면 null이다.
  final String? retryableMessage;

  bool get canRetry => errorMessage != null && !isSending;

  AgentConversationState copyWith({
    List<AgentChatMessage>? messages,
    AgentSearchDraft? searchDraft,
    String? lastQuestion,
    List<String>? exampleAnswers,
    List<String>? missingFields,
    bool? isStarted,
    bool? isSending,
    bool? isReadyToSearch,
    String? errorMessage,
    String? retryableMessage,
    bool clearError = false,
  }) => AgentConversationState(
    messages: messages ?? this.messages,
    searchDraft: searchDraft ?? this.searchDraft,
    // lastQuestion은 마지막 질문이 없는 상태(null)도 유효한 값이라
    // copyWith의 생략과 구분되지 않는다. 항상 명시적으로 넘긴다.
    lastQuestion: lastQuestion,
    exampleAnswers: exampleAnswers ?? this.exampleAnswers,
    missingFields: missingFields ?? this.missingFields,
    isStarted: isStarted ?? this.isStarted,
    isSending: isSending ?? this.isSending,
    isReadyToSearch: isReadyToSearch ?? this.isReadyToSearch,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    retryableMessage: clearError
        ? null
        : retryableMessage ?? this.retryableMessage,
  );

  /// 응답 한 턴을 반영한다. 실패 흔적은 지운다.
  AgentConversationState applyTurn(AgentTurn turn) => AgentConversationState(
    messages: [...messages, AgentChatMessage.fromAgent(turn.reply)],
    searchDraft: turn.searchDraft,
    lastQuestion: turn.nextQuestion,
    exampleAnswers: turn.exampleAnswers,
    missingFields: turn.missingFields,
    isStarted: true,
    isReadyToSearch: turn.isReadyToSearch,
  );
}
