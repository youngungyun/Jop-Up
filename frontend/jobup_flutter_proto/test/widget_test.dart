import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';

void main() {
  testWidgets('앱 실행 시 로그인 화면을 표시한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    expect(find.text('잡업 JobUp'), findsOneWidget);
    expect(find.text('카카오로 로그인'), findsOneWidget);
    expect(find.text('네이버로 로그인'), findsOneWidget);
  });
}
