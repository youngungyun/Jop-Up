import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../core/network/api_client.dart';
import '../data/agent_repository.dart';
import '../data/http_agent_repository.dart';
import '../models/agent_turn.dart';
import 'agent_conversation.dart';

final agentRepositoryProvider = Provider<AgentRepository>(
  // LLM 호출이 끼어 있어 기본 클라이언트(10초)로는 부족하다.
  (ref) => HttpAgentRepository(apiClient: ref.watch(aiAgentApiClientProvider)),
  name: 'agentRepositoryProvider',
);

final agentConversationProvider =
    NotifierProvider<AgentConversationController, AgentConversationState>(
      AgentConversationController.new,
      name: 'agentConversationProvider',
    );

class AgentConversationController extends Notifier<AgentConversationState> {
  @override
  AgentConversationState build() => const AgentConversationState();

  /// 화면 진입 시 한 번 호출한다. 이미 대화가 시작됐으면 아무것도 하지 않는다.
  Future<void> start() async {
    if (state.isStarted || state.isSending) return;

    state = state.copyWith(
      isSending: true,
      lastQuestion: state.lastQuestion,
      clearError: true,
    );
    await _run(() => ref.read(agentRepositoryProvider).start());
  }

  /// 사용자의 답변을 보낸다. 서버는 이 답변과 직전 draft만 보고 조건을 갱신한다.
  Future<void> send(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty || state.isSending) return;

    final draft = state.searchDraft;
    final lastQuestion = state.lastQuestion;
    state = state.copyWith(
      messages: [...state.messages, AgentChatMessage.fromUser(trimmed)],
      isSending: true,
      lastQuestion: lastQuestion,
      clearError: true,
    );
    await _run(
      () => ref
          .read(agentRepositoryProvider)
          .sendMessage(
            message: trimmed,
            searchDraft: draft,
            lastQuestion: lastQuestion,
          ),
      retryableMessage: trimmed,
    );
  }

  /// 실패한 요청을 그대로 다시 보낸다.
  ///
  /// 502·504는 요청이 실패했을 뿐 서버의 draft가 갱신되지 않았으므로 같은
  /// `message`·`searchDraft`로 재시도하면 진행 상황이 날아가지 않는다.
  Future<void> retry() async {
    if (state.isSending) return;

    final message = state.retryableMessage;
    if (message == null) {
      state = state.copyWith(
        isStarted: false,
        lastQuestion: state.lastQuestion,
        clearError: true,
      );
      return start();
    }

    final draft = state.searchDraft;
    final lastQuestion = state.lastQuestion;
    state = state.copyWith(
      isSending: true,
      lastQuestion: lastQuestion,
      clearError: true,
    );
    await _run(
      () => ref
          .read(agentRepositoryProvider)
          .sendMessage(
            message: message,
            searchDraft: draft,
            lastQuestion: lastQuestion,
          ),
      retryableMessage: message,
    );
  }

  /// 대화를 처음부터 다시 시작한다.
  void reset() {
    state = const AgentConversationState();
  }

  Future<void> _run(
    Future<AgentTurn> Function() request, {
    String? retryableMessage,
  }) async {
    try {
      final turn = await request();
      state = state.applyTurn(turn);
    } on ApiException catch (error) {
      state = state.copyWith(
        isSending: false,
        lastQuestion: state.lastQuestion,
        errorMessage: _messageFor(error),
        retryableMessage: retryableMessage,
      );
    } catch (_) {
      state = state.copyWith(
        isSending: false,
        lastQuestion: state.lastQuestion,
        errorMessage: 'AI 도우미와 연결하지 못했어요. 잠시 후 다시 시도해 주세요.',
        retryableMessage: retryableMessage,
      );
    }
  }

  String _messageFor(ApiException error) => switch (error.statusCode) {
    // 401은 ApiClient가 refresh를 시도하고, 그래도 실패하면 세션이 정리된다.
    401 => '로그인이 만료됐어요. 다시 로그인해 주세요.',
    // 요청 형식 오류는 프론트 버그다. 사용자에게는 재시도만 안내한다.
    400 => '요청을 처리하지 못했어요. 다시 시도해 주세요.',
    502 || 504 => '지금 AI 도우미가 응답하지 않아요. 잠시 후 다시 시도해 주세요.',
    _ => error.message,
  };
}
