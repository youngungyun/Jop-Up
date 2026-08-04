import '../../../core/network/api_client.dart';
import '../models/agent_search_draft.dart';
import '../models/agent_turn.dart';
import 'agent_repository.dart';

class HttpAgentRepository implements AgentRepository {
  const HttpAgentRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<AgentTurn> start() async {
    final response = await apiClient.post('/api/ai/agent/start');
    return _toTurn(response.data);
  }

  @override
  Future<AgentTurn> sendMessage({
    required String message,
    required AgentSearchDraft searchDraft,
    String? lastQuestion,
  }) async {
    final response = await apiClient.post(
      '/api/ai/agent/messages',
      body: {
        'message': message,
        'searchDraft': searchDraft.toJson(),
        'lastQuestion': lastQuestion,
      },
    );
    return _toTurn(response.data);
  }

  AgentTurn _toTurn(Object? data) {
    if (data is! Map<String, Object?>) {
      throw const ApiException(message: 'AI 도우미 응답을 확인하지 못했습니다.');
    }
    return AgentTurn.fromJson(data);
  }
}
