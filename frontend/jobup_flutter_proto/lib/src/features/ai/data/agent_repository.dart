import '../models/agent_search_draft.dart';
import '../models/agent_turn.dart';

abstract interface class AgentRepository {
  /// AI 화면 진입 시 한 번 호출한다. 요청 본문은 없고 서버가 JWT로 회원을 식별해
  /// 관심지역·경력·자격증·선호근무조건을 채운다.
  Future<AgentTurn> start();

  /// 사용자가 답변할 때마다 호출한다. [searchDraft]와 [lastQuestion]에는
  /// 직전 응답의 값을 손대지 말고 그대로 넣는다.
  Future<AgentTurn> sendMessage({
    required String message,
    required AgentSearchDraft searchDraft,
    String? lastQuestion,
  });
}
