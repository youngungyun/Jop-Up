import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/auth/auth_session.dart';

/// 로딩 단계에 멈춰 있는 세션. 실제 컨트롤러는 microtask로 곧바로
/// 다음 단계로 넘어가 버려서 로딩 화면을 붙잡아 둘 수 없다.
class _LoadingAuthSessionController extends AuthSessionController {
  @override
  AuthSession build() => const AuthSession(stage: AuthStage.loading);
}

void main() {
  const logoAsset = 'assets/images/jobup_logo.png';

  testWidgets('세션을 확인하는 동안 잡업 로고를 보여준다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWith(_LoadingAuthSessionController.new),
        ],
        child: const JobUpApp(),
      ),
    );
    // CircularProgressIndicator가 계속 돌아 pumpAndSettle은 끝나지 않는다.
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, logoAsset);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  test('로고 자산이 번들에 실제로 들어 있다', () async {
    // 경로가 문자열이라 오타가 나도 컴파일은 통과한다. 번들에서 직접 확인한다.
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await rootBundle.load(logoAsset);
    expect(data.lengthInBytes, greaterThan(0));
  });
}
