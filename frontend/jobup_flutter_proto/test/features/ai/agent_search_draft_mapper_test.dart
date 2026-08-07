import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/agent_search_draft.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/agent_search_draft_mapper.dart';

void main() {
  test('AI 검색 초안의 시군구 코드를 공고 검색 조건으로 옮긴다', () {
    const draft = AgentSearchDraft(
      districtName: '전남광주통합특별시 북구',
      sigunguCode: '29170',
      jobKeywords: ['포장', '정리'],
    );

    final filters = draft.toJobSearchFilters();

    expect(filters.sigunguCode, '29170');
    expect(filters.toQuery(), {'sigunguCode': '29170', 'keyword': '포장 정리'});
    expect(filters.summary, contains('전남광주통합특별시 북구'));
  });

  test('시군구 코드가 없으면 지역명을 적용 조건으로 표시하지 않는다', () {
    const draft = AgentSearchDraft(districtName: '전남광주통합특별시 북구');

    final filters = draft.toJobSearchFilters();

    expect(filters.sigunguCode, isNull);
    expect(filters.toQuery(), isEmpty);
    expect(filters.summary, isNot(contains('전남광주통합특별시 북구')));
  });
}
